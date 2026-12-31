class_name Overheard
extends SetPiece
## Two sentries who ask each other for the word, over and over. Whoever stands near enough and is not seen hears it.
##   "listen": metres   "flag": who knows it   "gives", "gear": for hearing it

const LINES: Array[Array] = [["old_guard", "Who's there?"], ["old_guard_two", "The nineteenth."], ["old_guard", "Pass, the nineteenth."]]
const EVERY: float = 2.6  ## seconds between two lines
const PAUSE: float = 5.0

var heard: int = 0  ## lines of this round
var _next: float = 1.2
var _line: int = 0


func tick(delta: float) -> void:
	if spent():
		return
	var calm: bool = band().here and band().up() and band().mood == Band.Mood.CALM
	var near: bool = _game.hero.alive() and _game.hero.position.distance_to(band().foes[0].position if band().here and not band().foes.is_empty() else place([0, 0])) < float(_about["listen"])
	if not calm or not near or band().foes.filter(func(foe: Foe) -> bool: return foe.alive()).size() < 2:
		heard = 0
		_line = 0
		return
	_next -= delta
	if _next > 0.0:
		return
	_game.hud.caption(World.person(LINES[_line][0])["name"], LINES[_line][1], true)
	heard += 1
	_line += 1
	_next = EVERY
	if _line == LINES.size():
		_line = 0
		_next = PAUSE
		finish(_about)
		_game.zone._remark("heard", "", "They'd said it so often that they sang it. Neither of them seemed to wonder what it was the nineteenth of.")
		_game.hud.toast("You know the word. When a sentry begins to wonder about you, walk up and say it.", PaperTheme.INK, 9.0)


func signs() -> Array[Dictionary]:
	if spent() or not band().here or not band().up() or _game.in_fight() or band().foes[0].position.distance_to(_game.hero.position) > 16.0:
		return []
	return [{"at": band().foes[0].position + Vector3(0, 3.0, 0), "seal": "听", "ink": PaperTheme.INK, "text": "They're saying something. Get closer, but not where they look"}]
