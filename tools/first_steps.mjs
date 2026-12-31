// What a newcomer does: make a hero, skip the prologue, join a sect, begin the first lesson, look at the quests, choose a journey, and meet somebody to fight.
// Usage: node tools/first_steps.mjs [--phone] [--film] [--pictures folder]   (after tools/web.sh)
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import path from 'node:path';

const require = createRequire(import.meta.url);
let playwright;
try { playwright = require('playwright'); } catch { playwright = require('playwright-core'); }
const phone = process.argv.includes('--phone');
const folder = process.argv.includes('--pictures') ? process.argv[process.argv.indexOf('--pictures') + 1] : '';
const root = path.resolve(import.meta.dirname, '../build/web');
const kinds = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const server = createServer(async (request, response) => {
	const file = path.join(root, path.normalize(new URL(request.url, 'http://x').pathname).replace(/\/$/, '/index.html'));
	try { const body = await readFile(file); response.writeHead(200, { 'content-type': kinds[path.extname(file)] ?? 'application/octet-stream' }).end(body); } catch { response.writeHead(404).end(); }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const browser = await playwright.chromium.launch({ executablePath: process.env.CHROME, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await (await browser.newContext(phone ? { viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true } : { viewport: { width: 1280, height: 720 } })).newPage();
const said = [];
page.on('console', (message) => said.push(message.text()));
const heard = async (word, seconds) => { for (let i = 0; i < seconds * 5; i += 1) { const line = said.find((one) => one.startsWith(word)); if (line) return line; await page.waitForTimeout(200); } return ''; };
let number = 0;
const picture = async (name) => { number += 1; if (folder) await page.screenshot({ path: path.join(folder, `${phone ? 'phone' : 'desk'}_${number}_${name}.png`) }); };
// The game prints where a button is, so that nothing here depends on the layout.
const press = async (text, seconds = 30) => {
	said.length = 0;
	const start = `BUTTON ${text} `;
	for (let i = 0; i < seconds * 10; i += 1) {
		// Twice at the same place: a page that has just opened still moves. Of several with this name, the first.
		const looks = [];
		let round = [];
		for (const line of said) { if (line === 'BUTTONS') { looks.push(round[0]); round = []; } else if (line.startsWith(start)) round.push(line); }
		const [before, last] = looks.slice(-2);
		if (last && last === before) {
			const [x, y] = last.slice(start.length).split(' ').map(Number);
			const { width, height } = page.viewportSize();
			if (phone) await page.touchscreen.tap(x * width, y * height); else await page.mouse.click(x * width, y * height, { delay: 80 });
			said.length = 0;
			return;
		}
		await page.waitForTimeout(100);
	}
	throw new Error(`No button "${text}"`);
};
let good = false;
try {
	await page.goto(`http://127.0.0.1:${server.address().port}/?tell=1`);
	await press('New hero');
	for (const step of ['body', 'face', 'clothes']) { await page.waitForTimeout(1200); await picture(step); await press('Next'); }
	if (process.argv.includes('--film')) {  // the opening instead: pictures of it, then Skip
		await press('Begin the story');
		for (let i = 0; i < 2; i += 1) { await page.waitForTimeout(3000); await picture('film'); }
		await press('Skip');
		await page.waitForTimeout(4000); await picture('yard');
		await press('Go on');
		await browser.close(); console.log('PASS'); process.exit(0);
	}
	await press('Skip the prologue: start with chapter 1');
	await press('Join');
	// The page of the chapter comes first, and a slow machine takes its time over it.
	for (let i = 0; i < 3; i += 1) { await press('Go on', i === 0 ? 120 : 30); if (i === 0) await picture('lesson'); }
	if (!await heard('LESSON', 20)) throw new Error('No lesson');
	await page.waitForTimeout(1500); await picture('road_begins');
	if (phone) await press('Menu');
	await press('Hero');
	await press('任务 Quests'); await page.waitForTimeout(1200); await picture('quests');
	await press('出行 Travel');
	await press('1');
	const foes = await heard('FOES ', 40);
	await page.waitForTimeout(2500); await picture('road');
	console.log(foes);
	good = Number(foes.slice(5)) > 0;
} catch (error) { console.log(String(error)); await picture('stuck'); }
await browser.close();
server.close();
console.log(good ? 'PASS' : 'FAIL');
process.exit(good ? 0 : 1);
