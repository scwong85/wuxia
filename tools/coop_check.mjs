// Compares the last results of the games in one round of tools/coop_test.sh.
import { readFileSync } from 'node:fs';

const [round, ...files] = process.argv.slice(2);
const problems = [];
const results = files.map((file) => {
	const lines = readFileSync(file, 'utf8').split('\n').filter((line) => line.startsWith('ARENA_RESULT '));
	return lines.length ? JSON.parse(lines.at(-1).slice(13)) : null;
});
const killed = round === 'keeper' ? 1 : 0;
const there = results.slice(killed);
there.forEach((result, i) => { if (!result) problems.push(`game ${i + 1 + killed} gave no result`); });
const good = there.filter((result) => result?.friends);
if (good.length < there.length) problems.push(`${there.length - good.length} games lost the room`);
// In an open land 'lives' lists everybody who has fallen for good. 'deaths' also has each time that one of a choir fell and got up
// again, and a game whose hero is far away does not hear of those.
const fields = round === 'world' ? ['lives', 'alive', 'keeper', 'term'] : ['lives', 'alive', 'deaths', 'keeper', 'term'];
for (const field of fields) {
	const kinds = new Set(good.map((result) => JSON.stringify(result[field])));
	if (kinds.size > 1) problems.push(`they do not agree on ${field}:\n  ${[...kinds].join('\n  ')}`);
}
for (const result of good) {
	if (result.friends.length !== 3 - killed) problems.push(`game ${result.me} sees ${result.friends.length} friends`);
	if (result.hits < 5) problems.push(`game ${result.me} hit only ${result.hits} times`);
	if (round === 'direct' && result.direct !== 3) problems.push(`game ${result.me} has ${result.direct} direct lines`);
}
if (good.length && good[0].deaths.length < 2) problems.push('hardly anybody died');
if (killed && good.some((result) => result.keeper === 1)) problems.push('nobody took over');
console.log(`${problems.length ? 'FAIL' : 'PASS'} co-op, ${round}: ${good.map((r) => `${r.hits} hits`).join(', ')}; ${good[0]?.deaths.length ?? 0} enemies died`);
if (problems.length) console.log(problems.join('\n'));
process.exit(problems.length ? 1 : 0);
