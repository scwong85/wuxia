// The browser version as an app: it can be installed, opens without a server, and a new version replaces the old one.
// Usage: node tools/pwa_test.mjs   (after tools/web.sh)
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import path from 'node:path';

const require = createRequire(import.meta.url);
let playwright;
try { playwright = require('playwright'); } catch { playwright = require('playwright-core'); }
const root = path.resolve(import.meta.dirname, '../build/web');
const kinds = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png', '.json': 'application/json' };
let online = true, version = 1;
const server = createServer(async (request, response) => {
	if (!online) { request.socket.destroy(); return; }
	const file = path.join(root, path.normalize(new URL(request.url, 'http://x').pathname).replace(/\/$/, '/index.html'));
	try {
		let body = await readFile(file);
		// Later versions are the same game with another number in the worker and a mark in the page.
		if (version > 1 && file.endsWith('service.worker.js')) body = body.toString().replace(/CACHE_VERSION = '/, `CACHE_VERSION = 'new${version}`);
		if (version > 1 && file.endsWith('index.html')) body = body.toString().replace('<head>', `<head><meta name="v${version}">`);
		response.writeHead(200, { 'content-type': kinds[path.extname(file)] ?? 'application/octet-stream', 'cache-control': 'max-age=600' }).end(body);
	} catch { response.writeHead(404).end(); }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const home = `http://127.0.0.1:${server.address().port}/`;
const browser = await playwright.chromium.launch({
	executablePath: process.env.CHROME, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const page = await (await browser.newContext({ viewport: { width: 640, height: 360 } })).newPage();
let starts = 0;
page.on('console', (message) => { if (message.text().startsWith('ARENA_READY')) starts += 1; });
const wait = async (test, seconds) => { for (let i = 0; i < seconds * 4; i += 1) { if (await test()) return true; await new Promise((go) => setTimeout(go, 250)); } return false; };
const ask = (question) => page.evaluate(question).catch(() => false);  // false while the page reloads
const open = async (address) => { const before = starts; await page.goto(address).catch(() => {}); return wait(() => starts > before, 60); };
let bad = 0;
const check = (what, good) => { console.log(`${good ? 'ok  ' : 'FAIL'} ${what}`); bad += good ? 0 : 1; };

check('the game starts', await open(home));
check('all files are kept after the first visit', await wait(() => ask(`caches.keys().then(async (names) => {
	const kept = await (await caches.open(names[0])).keys(); return ['html', 'js', 'wasm', 'pck'].every((kind) => kept.some((one) => one.url.endsWith('index.' + kind))); })`), 60));
const devtools = await page.context().newCDPSession(page);
// Playwright's windows are private ones, where nothing can be installed; everything else must be right.
const { installabilityErrors } = await devtools.send('Page.getInstallabilityErrors');
const errors = installabilityErrors.map((one) => one.errorId).filter((one) => one !== 'in-incognito');
check(`the browser can install it ${errors}`, errors.length === 0);
online = false;
check('it opens without a server', await open(home));
check('so does a link with something behind it', await open(`${home}?scene=arena`));
const shows = (number) => ask(`!!document.querySelector('meta[name=v${number}]') && !!navigator.serviceWorker.controller`);
online = true;
version = 2;
await open(`${home}?scene=arena`);
check('a new version is fetched while somebody plays', await wait(() => ask('navigator.serviceWorker.getRegistration().then((kept) => !!kept.waiting)'), 60));
await new Promise((go) => setTimeout(go, 3000));
check('and does not disturb them', !(await shows(2)));
await page.goto(home).catch(() => {});
check('it starts at the next visit', await wait(() => shows(2), 60));
await wait(() => false, 1);
version = 3;
await open(home);
check('at the title screen a new version starts by itself', await wait(() => shows(3), 60));
let before = starts;
check('and plays', await wait(() => starts > before, 60));
before = starts;
await new Promise((go) => setTimeout(go, 5000));
check('without starting again and again', starts === before);
await browser.close();
server.close();
console.log(bad ? 'FAIL' : 'PASS');
process.exit(bad ? 1 : 0);
