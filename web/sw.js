// Este arquivo só desativa o service worker antigo, que guardava uma cópia do
// app e continuava mostrando a versão velha depois de cada publicação.
// Não apague: os navegadores que já o instalaram precisam baixar esta versão.
self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      const keys = await caches.keys();
      await Promise.all(
        keys.filter((key) => key.startsWith('autonomo-app-')).map((key) => caches.delete(key))
      );
      await self.clients.claim();
      const clients = await self.clients.matchAll({ type: 'window' });
      await self.registration.unregister();
      // Recarrega uma única vez para abrir a versão atual.
      clients.forEach((client) => client.navigate(client.url).catch(() => {}));
    })()
  );
});
