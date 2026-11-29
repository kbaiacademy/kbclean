# KBClean - serveur local (aucune installation requise)
# Sert le dossier public/ et recoit les messages du formulaire de contact.
# Lancement : powershell -ExecutionPolicy Bypass -File server.ps1   (ou double-clic sur start.cmd)

param([int]$Port = 3000)

$ErrorActionPreference = 'Stop'
$Root       = Split-Path -Parent $MyInvocation.MyCommand.Path
$PublicDir  = [System.IO.Path]::GetFullPath((Join-Path $Root 'public'))
$DataDir    = Join-Path $Root 'data'
$CsvFile    = Join-Path $DataDir 'messages.csv'
$MaxBody    = 20KB

if (-not (Test-Path $DataDir)) { New-Item -ItemType Directory -Path $DataDir | Out-Null }

$Mime = @{
  '.html'='text/html; charset=utf-8'; '.css'='text/css; charset=utf-8'; '.js'='application/javascript; charset=utf-8'
  '.json'='application/json; charset=utf-8'; '.png'='image/png'; '.jpg'='image/jpeg'; '.jpeg'='image/jpeg'
  '.svg'='image/svg+xml'; '.ico'='image/x-icon'; '.webp'='image/webp'; '.txt'='text/plain; charset=utf-8'
  '.xml'='application/xml; charset=utf-8'; '.webmanifest'='application/manifest+json'
}

function Send-Bytes($ctx, [int]$status, [string]$type, [byte[]]$bytes) {
  $res = $ctx.Response
  $res.StatusCode = $status
  $res.ContentType = $type
  $res.Headers['X-Content-Type-Options'] = 'nosniff'
  $res.Headers['Referrer-Policy'] = 'strict-origin-when-cross-origin'
  $res.ContentLength64 = $bytes.Length
  $res.OutputStream.Write($bytes, 0, $bytes.Length)
  $res.OutputStream.Close()
}

function Send-Json($ctx, [int]$status, $obj) {
  $bytes = [System.Text.Encoding]::UTF8.GetBytes(($obj | ConvertTo-Json -Compress))
  Send-Bytes $ctx $status 'application/json; charset=utf-8' $bytes
}

function Clean([string]$s, [int]$max) {
  if ($null -eq $s) { return '' }
  $s = ($s -replace '[\x00-\x08\x0B\x0C\x0E-\x1F]', '').Trim()
  if ($s.Length -gt $max) { $s = $s.Substring(0, $max) }
  return $s
}

function Csv([string]$s) {
  # Neutralise les formules Excel et echappe les guillemets
  if ($s -match '^[=+\-@]') { $s = "'" + $s }
  return '"' + ($s -replace '"', '""') + '"'
}

function Save-Message($ctx) {
  $req = $ctx.Request
  if ($req.ContentLength64 -gt $MaxBody) { return Send-Json $ctx 413 @{ ok = $false; error = 'Message trop long.' } }
  $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
  $raw = $reader.ReadToEnd(); $reader.Close()
  try { $d = $raw | ConvertFrom-Json } catch { return Send-Json $ctx 400 @{ ok = $false; error = 'Requete invalide.' } }

  # Piege a robots : champ cache qui doit rester vide
  if ($d.website) { return Send-Json $ctx 200 @{ ok = $true } }

  $m = [ordered]@{
    date      = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    nom       = Clean $d.name 120
    entreprise= Clean $d.company 160
    courriel  = Clean $d.email 160
    telephone = Clean $d.phone 40
    service   = Clean $d.service 80
    message   = Clean $d.message 4000
    consentement = [bool]$d.consent
  }

  $errors = @()
  if ($m.nom.Length -lt 2) { $errors += 'Indiquez votre nom.' }
  if ($m.courriel -notmatch '^[^@\s]+@[^@\s]+\.[^@\s]+$') { $errors += 'Courriel invalide.' }
  if ($m.message.Length -lt 5) { $errors += 'Ecrivez un court message.' }
  if (-not $m.consentement) { $errors += 'Le consentement est requis.' }
  if ($errors.Count) { return Send-Json $ctx 422 @{ ok = $false; error = ($errors -join ' ') } }

  $utf8Bom = New-Object System.Text.UTF8Encoding($true)
  if (-not (Test-Path $CsvFile)) {
    [System.IO.File]::WriteAllText($CsvFile, "Date;Nom;Entreprise;Courriel;Telephone;Service;Message;Consentement`r`n", $utf8Bom)
  }
  $line = (@($m.date, $m.nom, $m.entreprise, $m.courriel, $m.telephone, $m.service, ($m.message -replace "`r?`n", ' / '), $(if ($m.consentement) { 'oui' } else { 'non' })) | ForEach-Object { Csv $_ }) -join ';'
  [System.IO.File]::AppendAllText($CsvFile, $line + "`r`n", $utf8Bom)

  Write-Host ("[{0}] Nouveau message de {1} <{2}>" -f $m.date, $m.nom, $m.courriel) -ForegroundColor Green
  Send-Json $ctx 200 @{ ok = $true }
}

function Serve-Static($ctx) {
  $path = [System.Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath)
  if ($path.EndsWith('/')) { $path += 'index.html' }
  $full = [System.IO.Path]::GetFullPath((Join-Path $PublicDir ($path.TrimStart('/') -replace '/', '\')))
  if (-not $full.StartsWith($PublicDir, [System.StringComparison]::OrdinalIgnoreCase)) {
    return Send-Bytes $ctx 403 'text/plain; charset=utf-8' ([System.Text.Encoding]::UTF8.GetBytes('Interdit'))
  }
  if (-not [System.IO.Path]::HasExtension($full) -and (Test-Path "$full.html" -PathType Leaf)) { $full = "$full.html" }
  if (Test-Path $full -PathType Leaf) {
    $ext = [System.IO.Path]::GetExtension($full).ToLower()
    $type = $Mime[$ext]; if (-not $type) { $type = 'application/octet-stream' }
    return Send-Bytes $ctx 200 $type ([System.IO.File]::ReadAllBytes($full))
  }
  $nf = Join-Path $PublicDir '404.html'
  Send-Bytes $ctx 404 'text/html; charset=utf-8' ([System.IO.File]::ReadAllBytes($nf))
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Start()
Write-Host ""
Write-Host "  KBClean est en ligne :  http://localhost:$Port" -ForegroundColor Cyan
Write-Host "  Messages enregistres dans : $CsvFile"
Write-Host "  Ctrl+C pour arreter."
Write-Host ""

try {
  while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    try {
      $p = $ctx.Request.Url.AbsolutePath
      if ($p -eq '/api/contact') {
        if ($ctx.Request.HttpMethod -eq 'POST') { Save-Message $ctx }
        else { Send-Json $ctx 405 @{ ok = $false; error = 'Methode non permise.' } }
      } elseif ($ctx.Request.HttpMethod -in 'GET','HEAD') {
        Serve-Static $ctx
      } else {
        Send-Json $ctx 405 @{ ok = $false; error = 'Methode non permise.' }
      }
    } catch {
      Write-Host "Erreur : $($_.Exception.Message)" -ForegroundColor Red
      try { Send-Json $ctx 500 @{ ok = $false; error = 'Erreur serveur.' } } catch {}
    }
  }
} finally {
  $listener.Stop()
}
