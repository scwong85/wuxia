// Takes a hero out of the browser build as a file, and lets another build of the game read it.
// Usage: node tools/carry_test.mjs <where the file goes> [program that is the game, with its arguments ...]
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { readFile, writeFile } from 'node:fs/promises';
import { spawnSync } from 'node:child_process';
import path from 'node:path';

const require = createRequire(import.meta.url);
let playwright;
try { playwright = require('playwright'); } catch { playwright = require('playwright-core'); }
const [file, ...game] = process.argv.slice(2);
const root = path.resolve(import.meta.dirname, '../build/web');
const kinds = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
const server = createServer(async (request, response) => {
	const wanted = path.join(root, path.normalize(new URL(request.url, 'http://x').pathname).replace(/\/$/, '/index.html'));
	try {
		const body = await readFile(wanted);
		response.writeHead(200, { 'content-type': kinds[path.extname(wanted)] ?? 'application/octet-stream' }).end(body);
	} catch { response.writeHead(404).end(); }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const browser = await playwright.chromium.launch({
	executablePath: process.env.CHROME, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const page = await browser.newPage({ viewport: { width: 640, height: 360 }, acceptDownloads: true });
let given = '';
page.on('console', (message) => { if (message.text().startsWith('HERO_GIVEN ')) given = message.text().split(' ')[1]; });
const [download] = await Promise.all([page.waitForEvent('download', { timeout: 90000 }),
	page.goto(`http://127.0.0.1:${server.address().port}/?scene=journey&auto=1&home=1&school=hanting&xp=44000&give=1`)]);
await download.saveAs(file);
await writeFile(`${file}.sum`, given);
await browser.close();
server.close();
console.log(`The browser gave a hero: ${given}`);
if (game.length) {
	const run = spawnSync(game[0], [...game.slice(1), '--headless', '--quit-after', '600', '--', 'scene=journey', `load=${path.resolve(file)}`], { encoding: 'utf8', timeout: 90000 });
	const read = /HERO_READ (\d+)(.*)/.exec(run.stdout + run.stderr);
	console.log(read ? read[0] : `Nothing was read.\n${run.stdout}${run.stderr}`);
	process.exit(given && read && read[1] === given ? 0 : 1);
}
