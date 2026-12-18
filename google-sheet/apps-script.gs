// À coller dans le Google Sheet : Extensions > Apps Script, puis Déployer > Nouveau déploiement > Application Web
// (Exécuter en tant que : Moi, Qui a accès : Tout le monde). Copier l'adresse …/exec dans GOOGLE_SHEET_URL (index.html).
function doPost(e) {
  const d = JSON.parse(e.postData.contents || '{}');
  // Empêche qu'une réponse soit lue comme une formule (=, +, -, @)
  const propre = v => { v = String(v || '').slice(0, 80); return /^[=+\-@]/.test(v) ? "'" + v : v; };
  const feuille = SpreadsheetApp.getActiveSpreadsheet().getSheets()[0];
  if (feuille.getLastRow() === 0) feuille.appendRow(['Date', 'Prénom', 'Un mot pour David', 'After']);
  feuille.appendRow([new Date(), propre(d.prenom), propre(d.mot), propre(d.after)]);
  return ContentService.createTextOutput('ok');
}
