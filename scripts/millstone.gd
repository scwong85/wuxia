class_name Millstone
extends CellarRoom
## The third room: a mill, and a mule that has walked around it for so long that it does not stop for anybody. The roller goes over whoever
## stands in its way. Those with the shields look at the hero and not at the mill.

const TURN: float = 5.6  ## seconds for a round
const FROM: float = 0.9
const TO: float = 4.4
const THICK: float = 0.5
const DAMAGE: float = 2.6
const AGAIN: float = 1.2
const AHEAD: float = 0.55  ## seconds that the ground is marked before it

var hit: int = 0  ## enemies that it has gone over
var angle: float = 0.0
var going: bool = false
var _arm: Node3D
var _roller: MeshInstance3D
var _mule: MeshInstance3D
var _struck: Dictionary[Fighter, float] = {}
var _danger: Danger


func first() -> int:
	return 252000


func room(delta: float) -> void:
	if _arm == null:
		if _near(place([0, 0]), 24.0):
			_build()
		return
	if inside():
		_say("near", "", "In the third room there was a mill, and a mule was walking around it. There was nothing under the stone. It looked at you with one eye as it went by, and it kept walking, like somebody who's been told to and never been told to stop.")
	going = not spent()
	if going:
		angle = fposmod(angle + TAU / TURN * delta, TAU)
		_roller.rotation.x += delta * 5.0
	_arm.rotation.y = angle
	_mule.position.y = absf(sin(angle * 9.0)) * 0.05 if going else 0.0
	var shown: Array[Dictionary] = []
	if going and inside():
		for i: int in 4:
			shown.append({"at": place([0, 0]) + _way(angle + TAU / TURN * AHEAD) * lerpf(FROM + 0.3, TO - 0.3, i / 3.0), "wide": 0.62, "share": 0.75})
	_danger.show_all(shown)
	if spent():
		return
	if _game.tide < first() + 1 and _game.shared.keeps() and fights():
		_go_to(first() + 1)
	for who: Fighter in _struck.keys():
		_struck[who] -= delta
		if _struck[who] <= 0.0 or not is_instance_valid(who):
			_struck.erase(who)
	for who: Fighter in _game.everyone:
		_go_over(who)
	if fallen() > 0:
		_say("plain", "", trick())
	if band().paid or band().gone:
		win()


static func _way(turn: float) -> Vector3:
	return Vector3(cos(turn), 0, -sin(turn))


## Whether the roller lies on this spot.
func is_on(at: Vector3) -> bool:
	var from: Vector3 = at - place([0, 0])
	var along: float = from.dot(_way(angle))
	return along > FROM and along < TO and absf(from.dot(_way(angle + PI * 0.5))) < THICK + 0.25


func _go_over(who: Fighter) -> void:
	if who is Follower or _struck.has(who) or not who.alive() or who.leap != null or not is_on(who.position):
		return
	_struck[who] = AGAIN
	var way: Vector3 = _way(angle + PI * 0.5)
	if who == _game.hero:
		_game.impact.sound.play("body_heavy", 2.0, 0.7)
		strike_hero(way, 0.08)
	elif who is Foe:
		hit += 1
		_game.impact.sound.play("body_heavy", 1.0, 0.8)
		_game.camera.kick(way, 0.4)
		_say("over", "", "The roller went over his foot, and then over the rest of him. The mule didn't look around.")
		if _game.shared.keeps():
			var move: Dictionary = StyleData.find_move("foe_axe.split").duplicate()
			move["damage"] = DAMAGE
			move["posture"] = 90.0
			move["heavy"] = true
			move["unparryable"] = true
			HitResolver.settle(_game.hero, who, move, way, true)


func ended() -> void:
	_say("stop", "", "You put your hand on the mule's neck and said “Whoa.” It stopped. It stood there with its ears going, listening for the mill. You had the idea that nobody had said that to it for twenty years.")


func busy() -> bool:
	return not spent() and fights()


func status() -> String:
	return Words.say("Under the roller: %d") % hit


func trick() -> String:
	return "Get the mill between you and them. The roller goes over shields. Jump when it comes to you."


func back() -> float:
	return 3.0


func _build() -> void:
	_danger = Danger.new()
	_game.scenery.add_child(_danger)
	_arm = Node3D.new()
	_game.scenery.add_child(_arm)
	_arm.position = place([0, 0])
	var post: Brushwork = Brushwork.new()
	post.box(Vector3(-0.2, 0, -0.2), Vector3(0.2, 1.7, 0.2), Brushwork.WOOD)
	post._cone(Vector3(0.1, 1.15, 0), 0.08, Vector3(5.2, 1.15, 0), 0.07, Brushwork.PLANK, 6)
	_arm.add_child(made_of(post))
	var stone: Brushwork = Brushwork.new()
	stone._cone(Vector3(FROM, 0, 0), THICK, Vector3(TO, 0, 0), THICK * 1.12, Brushwork.STONE, 10)
	for i: int in 5:  # so that one sees it roll
		var turn: float = TAU * i / 5.0
		stone._cone(Vector3(FROM, sin(turn) * THICK, cos(turn) * THICK), 0.05, Vector3(TO, sin(turn) * THICK * 1.12, cos(turn) * THICK * 1.12), 0.05, Brushwork.DARK, 4)
	_roller = made_of(stone)
	_roller.position.y = THICK
	_arm.add_child(_roller)
	_mule = Place.single("Mule")
	_arm.add_child(_mule)
	_mule.position = Vector3(5.0, 0, -0.7)
	_mule.rotation.y = PI
	_mule.scale = Vector3.ONE * 0.92


func leave() -> void:
	super()
	if _arm != null:
		_arm.queue_free()
		_danger.queue_free()
	_arm = null
