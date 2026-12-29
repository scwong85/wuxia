extends GutTest
## One game in a party of three, with a wire that only records. The friends are played by the test.

const K := FightState.Kind
const STEP: float = 1.0 / 60.0

var arena: Arena
var hero: Fighter
var foe: Dummy
var sent: Array[Array] = []


func before_each() -> void:
	arena = (load("res://scenes/arena.tscn") as PackedScene).instantiate()
	add_child_autofree(arena)
	await wait_until(func() -> bool: return arena.ready_to_play, 5.0)
	arena.set_process(false)
	hero = arena.hero
	foe = arena.dummies[0]
	sent.clear()
	Party.wire = func(message: Array, _target: int) -> void: sent.append(message)


func after_each() -> void:
	Party.leave()
	Party.wire = Callable()


func _sit_down(me: int, peers: Array) -> void:
	Party._on_joined(me, "123456", peers, 1)


func _run(seconds: float) -> void:
	var left: float = seconds
	while left > 0.00001:
		left -= STEP
		arena.auto_play = true
		arena.seconds = 0.001  # the bot rests
		arena.fought = 1.0
		arena._process(STEP)


func _kinds(kind: String) -> Array:
	return sent.filter(func(message: Array) -> bool: return message[0] == kind)


func _snap(term: int, number: int, state: K = K.FREE, life: int = 1, health: float = 420.0) -> Array:
	var all: PackedFloat32Array = []
	for dummy: Dummy in arena.dummies:
		all.append_array([(dummy as Foe).number, dummy.home.x, dummy.home.z, 0, 1, 0, 0, health, 0, state, life, 0, 0, 0, 0])
	return ["snap", term, number, 0, 0, all]


func test_a_guest_shows_its_hit_at_once_and_the_keeper_decides() -> void:
	_sit_down(2, [1.0])
	Party._hear(1, _snap(1, 1))
	assert_false(arena.shared.keeps())
	hero.position = foe.position + Vector3(0, 0, 1.4)
	hero.aim = Vector3(0, 0, -1)
	hero.press("light", arena.now)
	_run(0.25)
	assert_eq(foe.state, K.HURT, "without waiting for anybody")
	assert_lt(foe.health, foe.most_health)
	var claim: Array = _kinds("hit")[0]
	assert_eq(claim[4], "tingyu.light1")
	Party._hear(1, ["result", 1, 2, claim[1], 0, 1, "fell", 0.0, 0.0])
	assert_eq(foe.state, K.DOWN)
	assert_true(arena.shared.deaths.has("0:1"))
	_run(2.4)
	assert_eq(foe.state, K.DOWN, "only the keeper lets it get up")
	Party._hear(1, _snap(1, 500, K.FREE, 2))
	assert_eq(foe.state, K.FREE)
	assert_eq(foe.life, 2)


func test_the_keeper_settles_a_claim_once() -> void:
	_sit_down(1, [])
	assert_true(arena.shared.keeps())
	Party._on_peer_joined(2)
	var claim: Array = ["hit", 1, 0, foe.life, "tingyu.1", 0, Vector2(0, -1), Power.new().pack()]
	Party._hear(2, claim)
	var after: float = foe.health
	assert_lt(after, foe.most_health)
	assert_eq(_kinds("result").size(), 1)
	Party._hear(2, claim)
	assert_eq(foe.health, after, "the same claim again changes nothing")
	Party._hear(2, ["hit", 2, 0, foe.life + 5, "tingyu.1", 0, Vector2(0, -1), Power.new().pack()])
	assert_eq(foe.health, after, "nor does one about another life")
	Party._hear(2, ["hit", 3, 0, foe.life, "../secrets.1", 0, Vector2(0, -1), Power.new().pack()])
	Party._hear(2, ["hit", 4, 99, foe.life, "tingyu.1", 0, Vector2(0, -1), Power.new().pack()])
	assert_eq(foe.health, after, "nonsense is ignored")


func test_two_finishers_kill_once() -> void:
	_sit_down(1, [])
	Party._on_peer_joined(2)
	Party._on_peer_joined(3)
	foe.break_open()
	Party._hear(2, ["hit", 1, 0, foe.life, "tingyu.finisher", 0, Vector2(0, -1), Power.new().pack()])
	Party._hear(3, ["hit", 1, 0, foe.life, "hanyue.finisher", 0, Vector2(0, -1), Power.new().pack()])
	assert_eq(_kinds("result").map(func(message: Array) -> String: return message[6]), ["finish", "late"])


func test_a_silent_keeper_is_replaced_and_follows_when_it_wakes() -> void:
	_sit_down(2, [1.0, 3.0])
	Party._hear(1, _snap(1, 1))
	_run(2.0)
	assert_false(arena.shared.keeps())
	_run(1.0)
	assert_true(arena.shared.keeps(), "the lowest number goes first")
	assert_eq(arena.shared.term, 2)
	Party._hear(1, _snap(1, 90))
	assert_true(arena.shared.keeps(), "old news")
	Party._hear(1, _snap(3, 91))
	assert_false(arena.shared.keeps(), "somebody else took over later")


func test_the_next_one_waits_longer() -> void:
	_sit_down(3, [1.0, 2.0])
	Party._hear(1, _snap(1, 1))
	_run(2.9)
	assert_false(arena.shared.keeps())
	Party._hear(2, ["keep", 2])
	assert_eq(arena.shared.keeper, 2)


func test_open_claims_go_to_the_new_keeper() -> void:
	_sit_down(3, [1.0, 2.0])
	Party._hear(1, _snap(1, 1))
	hero.position = foe.position + Vector3(0, 0, 1.4)
	hero.aim = Vector3(0, 0, -1)
	hero.press("light", arena.now)
	_run(0.25)
	assert_eq(_kinds("hit").size(), 1)
	Party._hear(2, ["keep", 2])
	assert_eq(_kinds("hit").size(), 2)


func test_when_the_keeper_leaves_the_next_takes_over_at_once() -> void:
	_sit_down(2, [1.0])
	Party._hear(1, _snap(1, 1))
	Party._on_peer_left(1)
	_run(0.05)
	assert_true(arena.shared.keeps())
	assert_true(arena.shared.allies.is_empty())


func test_down_and_revive() -> void:
	_sit_down(1, [])
	Party._on_peer_joined(2)
	hero.health = 0.0
	hero.fall()
	var ally: Ally = arena.shared.allies[2]
	ally.guide.hear(Vector3(30, 0, 0), Vector3(0, 0, 1), Vector3.ZERO)
	_run(4.0)
	assert_eq(hero.state, K.DOWN, "alone nobody gets up")
	ally.guide.hear(hero.position + Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3.ZERO)
	ally.position = ally.guide.place
	_run(3.2)
	assert_true(hero.alive())
	assert_almost_eq(hero.health, hero.most_health * 0.5, 1.0)


func test_everybody_down_starts_again() -> void:
	_sit_down(1, [])
	Party._on_peer_joined(2)
	hero.fall()
	Party._hear(2, ["act", "down", "", Vector3.ZERO, Vector3(0, 0, 1), 0, 0.0])
	_run(2.2)
	assert_true(hero.alive())
	assert_eq(_kinds("reset").size(), 1)


func test_friends_are_shown() -> void:
	_sit_down(1, [])
	Party._on_peer_joined(2)
	Party._hear(2, ["who", {"name": "Ann\n", "look": 1, "direct": false}])
	var ally: Ally = arena.shared.allies[2]
	assert_eq(ally.label, "Ann")
	Party._hear(2, ["act", "move", "hanyue.1", Vector3(1, 0, 1), Vector3(1, 0, 0), 1, 0.5])
	assert_eq(ally.running_move()["name"], "开山门")
	assert_false(ally.held.visible)
	assert_lt(ally.faint, 1.0)
	Party._hear(2, ["act", "move", "no.such", Vector3(1, 0, 1), Vector3(1, 0, 0), 1, 0.5])
	assert_eq(ally.running_move()["name"], "开山门")


func test_leaving_ends_it_cleanly() -> void:
	_sit_down(2, [1.0])
	Party._hear(1, _snap(1, 1))
	Party.leave()
	assert_true(arena.shared.keeps())
	assert_true(foe.mine and foe.rises and hero.rises)
	assert_eq(arena.everyone.size(), 6)


func test_a_guest_hears_of_its_kill_and_of_poison() -> void:
	_sit_down(2, [1.0])
	Party._hear(1, _snap(1, 1))
	var build: Build = Build.new()
	build.inner = "yinfeng"
	hero.learn(build)
	hero.position = foe.position + Vector3(0, 0, 1.4)
	hero.aim = Vector3(0, 0, -1)
	hero.press("light", arena.now)
	_run(0.25)
	assert_eq(hero.art.marks(), 0)
	Party._hear(1, ["result", 1, 2, (_kinds("hit")[0] as Array)[1], 0, 1, "fell", 0.0, 0.0])
	assert_eq(hero.art.marks(), 1, "the edge knows")
	var news: Array = _snap(1, 2)
	news[5][Wire.FOE + 13] = 6.0
	news[5][Wire.FOE + 14] = 0.025
	Party._hear(1, news)
	assert_almost_eq(arena.foes[1].vigour(), 0.85, 0.001, "a friend's poison makes it weaker for everybody")
