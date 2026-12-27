// Opens build/web in a real browser, lets a scene test itself and reports errors and frame times.
// Usage: node tools/web_check.mjs [--scene arena|proof] [--seconds 15] [--count 30] [--width 1280] [--picture file.png] [--also move=saoye.dragons] [--phone] [--need60]
// A machine without a graphics card draws in software, so only --need60 makes slow frames a failure.
// Needs playwright or playwright-core; CHROME can name the browser to use.
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import path from 'node:path';

const require = createRequire(import.meta.url);
let playwright;
try { playwright = require('playwright'); } catch { playwright = require('playwright-core'); }
const args = process.argv.slice(2);
const flag = (name) => args.includes(`--${name}`);
const option = (name, normal) => (flag(name) ? args[args.indexOf(`--${name}`) + 1] : normal);

const root = path.resolve(import.meta.dirname, '../build/web');
const kinds = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const server = createServer(async (request, response) => {
	const file = path.join(root, path.normalize(new URL(request.url, 'http://x').pathname).replace(/\/$/, '/index.html'));
	try {
		const body = await readFile(file);
		response.writeHead(200, { 'content-type': kinds[path.extname(file)] ?? 'application/octet-stream' }).end(body);
	} catch { response.writeHead(404).end(); }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));

const browser = await playwright.chromium.launch({
	executablePath: process.env.CHROME, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const page = await browser.newPage(flag('phone')
	? { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true } : { viewport: { width: Number(option('width', 1280)), height: Math.round(Number(option('width', 1280)) * 9 / 16) } });
const errors = [];
const scene = option('scene', 'arena');
const word = scene === 'proof' ? 'PROOF' : 'ARENA';
let result, ready;
page.on('pageerror', (error) => errors.push(String(error)));
page.on('console', (message) => {
	const text = message.text();
	if (text.startsWith(`${word}_READY`)) ready = Date.now();
	else if (text.startsWith(`${word}_RESULT `)) result = JSON.parse(text.slice(13));
	else if (message.type() === 'error' && !/favicon/.test(text)) errors.push(text);
});
const start = Date.now();
const seconds = Number(option('seconds', 15));
const query = scene === 'proof' ? `test=${seconds}&count=${option('count', 30)}` : `auto=1&attack=1&seconds=${seconds}&${option('also', '')}`;
await page.goto(`http://127.0.0.1:${server.address().port}/?scene=${scene}&${query}`);
while (!result && Date.now() - start < 60000 + seconds * 1000) await page.waitForTimeout(250);
if (option('picture')) await page.screenshot({ path: option('picture') });
await browser.close();
server.close();
console.log(ready ? `Ready after ${((ready - start) / 1000).toFixed(1)} s` : 'Never became ready');
console.log(result ?? 'No result');
if (errors.length) console.log(`${errors.length} errors:\n${errors.slice(0, 10).join('\n')}`);
const good = result && !errors.length && (scene === 'proof' ? result.firstHitMs > 0 : (result.hits > 0 || scene === 'breaking') && result.problems === 0) && (!flag('need60') || result.holds60);
console.log(good ? 'PASS' : 'FAIL');
process.exit(good ? 0 : 1);
