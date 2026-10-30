/* Yenebet service worker: assets are cached after first visit, so repeat visits and slow networks stay fast. */
var V='yb-185', STATIC=/\/(assets|css|js)\//;
self.addEventListener('install',function(e){ self.skipWaiting(); });
self.addEventListener('activate',function(e){ e.waitUntil(caches.keys().then(function(ks){ return Promise.all(ks.filter(function(k){ return k!==V; }).map(function(k){ return caches.delete(k); })); }).then(function(){ return self.clients.claim(); })); });
self.addEventListener('fetch',function(e){
  var r=e.request; if(r.method!=='GET'||new URL(r.url).origin!==location.origin) return;
  var u=new URL(r.url);
  if(STATIC.test(u.pathname)){ /* versioned files: cache first */
    e.respondWith(caches.open(V).then(function(c){ return c.match(r).then(function(h){ return h||fetch(r).then(function(n){ if(n.ok) c.put(r,n.clone()); return n; }); }); })); return; }
  if(/\/pages\//.test(u.pathname)||r.mode==='navigate'){ /* pages: network first, cache as offline fallback */
    e.respondWith(fetch(r).then(function(n){ if(n.ok){ var cp=n.clone(); caches.open(V).then(function(c){ c.put(r,cp); }); } return n; }).catch(function(){ return caches.match(r); })); }
});
