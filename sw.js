self.addEventListener('install',function(){self.skipWaiting()});
self.addEventListener('fetch',function(e){if(e.request.method!=='GET')return;e.respondWith(fetch(e.request).then(function(r){var c=r.clone();caches.open('status-v1').then(function(k){k.put(e.request,c)});return r}).catch(function(){return caches.match(e.request)}))});
