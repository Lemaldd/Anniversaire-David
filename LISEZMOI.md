# Site d'invitation – Anniversaire David 25 ans

## Mettre le site en ligne (GitHub Pages, gratuit)
1. Créez un compte sur github.com puis un nouveau dépôt **public** (ex. `anniv-david`).
2. Cliquez sur « Add file » > « Upload files » et déposez tout le contenu de ce dossier
   (index.html, manifest.json, sw.js et le dossier icons).
3. Allez dans Settings > Pages, choisissez « Deploy from a branch », branche `main`, dossier `/ (root)`, puis Save.
4. Après une minute, le site est en ligne à l'adresse `https://VOTRE-NOM.github.io/anniv-david/`.

(Netlify Drop, app.netlify.com/drop, marche aussi : glissez simplement le dossier.)

## Installer l'appli depuis Chrome
- **Ordinateur** : ouvrez le lien dans Chrome, puis cliquez sur l'icône « Installer » à droite de la barre d'adresse
  (ou menu ⋮ > « Caster, enregistrer et partager » > « Installer la page en tant qu'appli »).
- **Android** : ouvrez le lien dans Chrome, menu ⋮ > « Ajouter à l'écran d'accueil » > « Installer ».
- **iPhone** : ouvrez le lien dans Safari, bouton Partager > « Sur l'écran d'accueil ».

Le compte à rebours vise le samedi 30 janvier 2027 à minuit (heure de Paris).

## Recevoir les réponses du formulaire dans un Google Sheet
1. Créez un Google Sheet vide (sheets.new), par exemple « Réponses anniversaire David ».
2. Menu Extensions > Apps Script, effacez le code et collez le contenu de `google-sheet/apps-script.gs`, puis enregistrez.
3. Déployer > Nouveau déploiement > type « Application Web ». Exécuter en tant que : **Moi**. Qui a accès : **Tout le monde**. Autorisez l'accès quand Google le demande.
4. Copiez l'adresse qui finit par `/exec` et collez-la dans `GOOGLE_SHEET_URL` en haut du script de `index.html`.

Chaque envoi ajoute une ligne : date, prénom, mot pour David, Oui/Non à l'After.
