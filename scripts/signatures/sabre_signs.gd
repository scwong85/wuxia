## The signatures of the five sabre styles.


static func make(rule: String) -> Signature:
	return {"cut_off": CutOff, "thin_ice": ThinIce, "wind": Wind, "tide": Tide, "stake": Stake}[rule].new()


## 断江: a cut into the enemy's own blow cuts it off.
class CutOff extends Signature:
	func _flows(target: Fighter) -> bool:
		if target.state == Fighter.Kind.ATTACK:
			return true
		return chimes() and (target.chill >= 2.0 or target.state == Fighter.Kind.HELD and target.hold == Power.Hold.FROST)

	func hit_landing(target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		if _flows(target):
			if target.state == Fighter.Kind.ATTACK:
				did()
			power.damage *= 1.0 + num("gain") * might()
			power.posture *= 1.0 + num("posture") * might()
			if chimes():  # 冰河
				power.chill += num("chill")
			if every("seen", 0.4):
				who.show_art("shove", target.position, who.facing(), 1.0)

	func stored() -> float:
		return 1.0 if who.foes.any(func(foe: Fighter) -> bool: return foe.alive() and foe.position.distance_to(who.position) < 4.0 and _flows(foe)) else 0.0


## 薄冰: light cuts leave ice on the sabre. 强 breaks it over everybody in front.
class ThinIce extends Signature:
	var _ice: int = 0
	var _due: int = 0

	func hit_landed(hit: Dictionary, id: String) -> void:
		if part(id) == "basic":
			if every("ice", 0.12):
				_ice = mini(_ice + 1, most())
		elif _due > 0:
			var layers: int = _due
			_due = 0
			if layers >= most():
				did()
			var at: Vector3 = (hit["target"] as Fighter).position
			who.show_art("shatter", at, hit["direction"], 0.7 + 0.15 * layers)
			var more: Dictionary = {"chill": num("chill") * layers}
			if chimes():  # 冰火
				more["bleed"] = num("burns") * layers
				who.show_art("burst", at, hit["direction"], 1.8)
			around(at, 3.2, num("shard") * layers * might(), more, "air.shove" if layers >= 4 else WayArt.TOUCH)

	func form_started(form: FormClock) -> void:
		if part(form.id) in ["strong", "ultimate"] and _ice > 0:
			_due = _ice
			_ice = 0

	func marks() -> int:
		return _ice

	func most() -> int:
		return 6


## 朔风: whoever never stops is not stopped by small hits.
class Wind extends Signature:
	var _blows: float = 0.0  ## 0 to 5
	var _left: float = 0.0

	func hit_landed(_hit: Dictionary, _id: String) -> void:
		_left = num("lasts")

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, _id: String) -> void:
		power.damage *= 1.0 + num("gain") * int(_blows) * might()

	func killed(_target: Fighter) -> void:
		if chimes():  # 血风
			_blows = 5.0
			_left = num("lasts")
			who.kit.sooner(style, num("sooner"))
			who.show_art("sweep", who.position, who.facing(), 2.0)

	func tick(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			_blows = 0.0
			return
		if _blows < 5.0 and _blows + delta * 0.9 >= 5.0:
			did()
		_blows = minf(_blows + delta * 0.9, 5.0)

	func steady() -> bool:
		return held() and _blows >= 1.0

	func marks() -> int:
		return int(_blows)

	func most() -> int:
		return 5

	func stored() -> float:
		return clampf(_left / num("lasts", 1.0), 0.0, 1.0)


## 退潮: every cut steps back and fills the tide. 强 lets it flood forward.
class Tide extends Signature:
	var _tide: int = 0
	var _flood: FormClock
	var _with: int = 0

	func shaped(move: Dictionary, id: String) -> Dictionary:
		if part(id) != "strong" or _tide == 0:
			return move
		var made: Dictionary = move.duplicate()
		made["dash"] = move["dash"].duplicate()
		made["dash"]["metres"] = float(move["dash"]["metres"]) + num("metres") * _tide
		return made

	func form_started(form: FormClock) -> void:
		match part(form.id):
			"basic":
				_tide = mini(_tide + 1, most())
			"strong":
				if _tide > 0:
					if _tide >= most():
						did()
					who.show_art("curtain", who.position, who.heading(), 1.0 + _tide * 0.7)
					_flood = form
					_with = _tide
					_tide = 0

	func hit_landing(target: Fighter, _move: Dictionary, power: Power, id: String) -> void:
		if who.form != null and who.form == _flood:
			power.damage *= 1.0 + num("gain") * _with * might()
			power.posture *= 1.0 + num("gain") * _with * might()
		if chimes() and part(id) == "basic" and target.resist < 0.5:  # 吞潮
			power.pull = maxf(power.pull, num("pull"))

	func hit_landed(_hit: Dictionary, id: String) -> void:
		if chimes() and part(id) == "strong":
			who.gain_qi(3.0)
			who.kit.sooner(style, 0.35)

	func marks() -> int:
		return _tide

	func most() -> int:
		return 4


## 孤注: 强 costs health. The less there is left, the more it does.
class Stake extends Signature:
	var _paid: FormClock

	func form_started(form: FormClock) -> void:
		if part(form.id) != "strong" or not every("price", 1.5):
			return
		_paid = form
		var price: float = minf(who.most_health * num("price"), who.health - 1.0)
		if price > 0.0:
			who.health -= price
			who.show_art("whet", who.position, who.facing(), 1.3)
			if chimes():  # 同归
				who.show_art("back", who.position, who.facing(), 2.6)
				around(who.position, 3.2, num("shares"))

	func hit_landing(_target: Fighter, _move: Dictionary, power: Power, id: String) -> void:
		if part(id) in ["strong", "ultimate"]:
			power.damage *= 1.0 + (num("least") + num("gain") * (1.0 - who.health / who.most_health)) * might()

	func hit_landed(hit: Dictionary, id: String) -> void:
		if part(id) == "strong" and hit["result"] in ["fell", "finish", "break"] and every("won", 1.0):
			did()
			who.heal(who.most_health * num("won"))

	func stored() -> float:
		return 1.0 - who.health / who.most_health
