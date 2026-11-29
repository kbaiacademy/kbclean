# KBClean — site vitrine

Site vitrine de KBClean (services de nettoyage commercial). Il roule localement sur **http://localhost:3000**.

## Démarrer
- Double-cliquez sur `start.cmd`, ou dans PowerShell :
  `powershell -ExecutionPolicy Bypass -File server.ps1 -Port 3000`
- Aucune installation requise (le serveur tourne avec PowerShell, déjà présent sur Windows).

## Structure
- `public/index.html` : la page d'accueil (services, produits sains, secteurs, comparaison « La différence KBClean », équipe, FAQ, contact)
- `public/css/style.css` : le design (couleurs du logo dans `:root`)
- `public/js/main.js` : menu mobile, animations, envoi du formulaire
- `public/confidentialite.html`, `public/404.html` : pages secondaires
- `public/assets/` : logos tirés du dossier Branding
- `server.ps1` : serveur local + réception des messages du formulaire
- `data/messages.csv` : les messages reçus (s'ouvre dans Excel), créé au premier message

## À compléter avant la mise en ligne
- Courriel, heures et zone desservie (rechercher `info@kbclean.com` dans `public/`) — téléphone déjà à jour : +1 240 320 4528
- Photos réelles de l'équipe (les photos actuelles viennent d'Unsplash, libres de droits)
- Témoignages et chiffres réels de clients, si vous en avez
