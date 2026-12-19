// Minimal service worker so Chrome lets the owner install the admin page as an app.
// It doesn't cache anything: the menu must always be live.
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", e => e.waitUntil(self.clients.claim()));
self.addEventListener("fetch", () => {});
