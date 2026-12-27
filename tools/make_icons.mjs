import { createRequire } from 'node:module'; import fs from 'node:fs';
const { chromium } = createRequire(import.meta.url)('playwright');
const svg = fs.readFileSync('assets/icon/icon.svg','utf8');
const inner = svg.replace(/^<svg[^>]*><rect[^>]*\/>/, '').replace('</svg>','');
const b = await chromium.launch(); const p = await b.newPage();
const shot = async (size, body, out) => { await p.setViewportSize({width:size,height:size}); await p.setContent(`<style>*{margin:0}</style>${body}`); await p.screenshot({path:out, omitBackground:true}); };
await shot(192, svg.replace('<svg','<svg width=192 height=192'), 'assets/icon/icon_192.png');
// Only the middle two thirds of an adaptive icon are sure to be seen.
await shot(432, `<svg width=432 height=432 viewBox="-32 -32 192 192">${inner}</svg>`, 'assets/icon/icon_front.png');
await shot(432, `<div style="width:432px;height:432px;background:#ede6d6"></div>`, 'assets/icon/icon_back.png');
await b.close();
