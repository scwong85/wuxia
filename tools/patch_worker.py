"""Changes three things in the service worker that Godot 4.8 writes into build/web. Run by tools/web.sh.

- Every address of the page (/, ?room=123456) gets the kept page. Godot only knows index.html, so a link would mix a
  new page with an old game, and would not open at all without a connection.
- What goes into the cache is checked with the server first, because hosts let browsers keep files for some minutes.
"""
from pathlib import Path

worker = Path(__file__).resolve().parents[1] / "build/web/index.service.worker.js"
text = worker.read_text()
for old, new in (
    ("let cached = await cache.match(event.request);", "let cached = await cache.match(isNavigate ? CACHED_FILES[0] : event.request);"),
    ("cache.addAll(CACHED_FILES)", "cache.addAll(CACHED_FILES.map((name) => new Request(name, { cache: 'no-cache' })))"),
    ("response = await self.fetch(event.request);", "response = await self.fetch(event.request, isCacheable ? { cache: 'no-cache' } : undefined);"),
):
    if text.count(old) != 1:
        raise SystemExit(f"The service worker has changed, look at tools/patch_worker.py: {old}")
    text = text.replace(old, new)
if '"index.html"' not in text.split("CACHED_FILES = ")[1][:20]:
    raise SystemExit("index.html must be the first cached file")
worker.write_text(text)
