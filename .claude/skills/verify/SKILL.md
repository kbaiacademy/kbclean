---
name: verify
description: Comment lancer et vérifier le site KBClean (serveur PowerShell + captures Edge headless) sans toucher aux vrais messages.
model: sonnet
---

# Vérifier le site KBClean

## Lancer isolé (ne pas écrire dans le vrai data/messages.csv)
```powershell
$t = "$env:CLAUDE_JOB_DIR\tmp\site"   # ou tout dossier temporaire
New-Item -ItemType Directory -Force $t | Out-Null
Copy-Item server.ps1, public $t -Recurse
Start-Process powershell -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',"$t\server.ps1",'-Port','3099' -WindowStyle Hidden -PassThru
```
Port 3099 pour ne pas entrer en conflit avec le serveur de l'utilisateur (3000).

## Parcours utiles
- Pages : `/`, `/confidentialite`, `/nexiste-pas` (doit donner 404), `/css/style.css`, `/js/main.js`.
- Formulaire : `POST /api/contact` en JSON (`name,company,email,phone,service,message,consent,website`). Réponse `{"ok":true}`, ligne ajoutée dans `$t\data\messages.csv`. Données invalides → 422.

## Captures d'écran (pas de Node ; Edge est installé)
```powershell
$edge = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
& $edge --headless=new --disable-gpu --hide-scrollbars --force-prefers-reduced-motion "--user-data-dir=$t\edgeprof" --window-size=1400,1200 --virtual-time-budget=6000 "--screenshot=$t\shot.png" http://localhost:3099/#section
```
- Capturer seulement la zone utile (fenêtre 1400×1200 sur l'ancre de la section modifiée) plutôt que la page entière : les images géantes coûtent cher à lire. Lire une capture à la fois.
- `--force-prefers-reduced-motion` est **indispensable** : sinon les sections `.reveal` restent invisibles (opacité 0) et une URL avec `#ancre` donne une capture toute blanche.
- Largeur ≤ 1080 px → menu hamburger ; ≤ 640 px → mise en page mobile. Recadrer les grandes captures avec System.Drawing avant de les lire.

## Nettoyage
Arrêter le processus lancé et supprimer le dossier temporaire.
