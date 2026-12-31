const CACHE = 'anniv-david-v184';
const MEDIAS = 'anniv-david-medias'; // photos, sons, icônes, polices : gardés d'une version du site à l'autre, pour ne pas tout retélécharger
const FILES = ['./', 'index.html', 'manifest.json'];
const FILES_MEDIAS = ['icons/icon-192.png', 'icons/icon-512.png', 'polices/righteous.woff2', 'polices/cormorant.woff2', 'polices/cormorant-italique.woff2'];
self.addEventListener('install', e => { e.waitUntil(Promise.all([caches.open(CACHE).then(c => c.addAll(FILES)), caches.open(MEDIAS).then(c => c.addAll(FILES_MEDIAS))])); self.skipWaiting(); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE && k !== MEDIAS).map(k => caches.delete(k))))); self.clients.claim(); });
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || e.request.headers.has('range')) return; // l'audio et la vidéo se chargent par morceaux : on laisse le navigateur faire
  const url = new URL(e.request.url);
  // Photos, images et sons du site : affichés tout de suite depuis la mémoire du téléphone,
  // puis revérifiés en arrière-plan (un fichier remplacé sous le même nom arrive à la visite suivante)
  if (url.origin === location.origin && /\/(img|audio|icons|polices)\//.test(url.pathname)) {
    e.respondWith(caches.open(MEDIAS).then(c => c.match(e.request).then(enMemoire => {
      const reseau = fetch(e.request).then(r => { if (r.status === 200) c.put(e.request, r.clone()); return r; });
      if (enMemoire) { e.waitUntil(reseau.catch(() => {})); return enMemoire; }
      return reseau;
    })));
    return;
  }
  // Page et reste : toujours la dernière version, la mémoire ne sert que hors connexion
  e.respondWith(fetch(e.request).then(r => { const copy = r.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); return r; })
    .catch(() => caches.match(e.request)));
});
