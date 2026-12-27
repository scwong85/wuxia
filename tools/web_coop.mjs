// Two browsers open build/web and fight in one room over a local relay. Checks that they meet, get a direct line
// (WebRTC) and agree on the enemies. Usage: node tools/web_coop.mjs [--picture file.png]   (npm ci in server/relay first)
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import path from 'node:path';

const require = createRequire(import.meta.url);
let playwright;
try { playwright = require('playwright'); } catch { playwright = require('playwright-core'); }
const relay = await require('../server/relay/server.js').start(0);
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
const errors = [];

async function open(extra) {
	// A context each, because a hidden tab would stand still.
	const page = await (await browser.newContext({ viewport: { width: 480, height: 270 } })).newPage();
	const game = { page };
	page.on('pageerror', (error) => errors.push(String(error)));
	page.on('console', (message) => {
		const text = message.text();
		if (text.startsWith('PARTY_ROOM ')) game.room = text.slice(11);
		else if (text.startsWith('ARENA_RESULT ')) game.result = JSON.parse(text.slice(13));
		else if (message.type() === 'error' && !/favicon/.test(text)) errors.push(text);
	});
	await page.goto(`http://127.0.0.1:${server.address().port}/?scene=arena&auto=1&attack=1&players=2&seconds=14&relay=ws://127.0.0.1:${relay.port}&${extra}`);
	return game;
}
const wait = async (test, seconds) => { for (let i = 0; i < seconds * 4 && !test(); i += 1) await new Promise((go) => setTimeout(go, 250)); return test(); };

const first = await open('host=1');
await wait(() => first.room, 60);
const second = await open(`room=${first.room}`);
await wait(() => first.result && second.result, 180);
await new Promise((go) => setTimeout(go, 4000));
// A slow machine can lose the direct line for a moment. The games then talk over the relay and must find it again.
await wait(() => first.result?.direct === 1 && second.result?.direct === 1, 60);
await new Promise((go) => setTimeout(go, 1500));
if (args('picture')) await second.page.screenshot({ path: args('picture') });
function args(name) { const at = process.argv.indexOf(`--${name}`); return at > 0 ? process.argv[at + 1] : ''; }
const [a, b] = [first.result, second.result];
console.log(a ?? `The first game (room ${first.room}) gave no result`, b ?? 'The second game gave no result');
// The first game fought alone until the second came, so it may know of more deaths.
const agree = a && b && ['lives', 'alive', 'term'].every((field) => JSON.stringify(a[field]) === JSON.stringify(b[field]))
	&& b.deaths.length > 0 && b.deaths.every((death) => a.deaths.includes(death));
const good = agree && a.direct === 1 && b.direct === 1 && !errors.length;
if (errors.length) console.log(errors.slice(0, 8).join('\n'));
console.log(good ? 'PASS' : 'FAIL');
await browser.close();
server.close();
await relay.stop();
process.exit(good ? 0 : 1);
