class_name Dummy
extends Fighter
## Something to practise on. It goes back to its place after a beating, and attacks slowly when told to.

const REST: float = 1.3  ## seconds between two attacks of the same dummy

var home: Vector3
var attacks: bool = false
var _wait: float = 0.6
var _calm: float = 0.0


func _init(kind: String, style_id: String, weapon: String, place: Vector3, size: float = 1.0) -> void:
	super(kind, [style_id], weapon, 420.0)
	home = place
	position = place
	scale = Vector3.ONE * size
	tint = Color(0.55, 0.20, 0.15)


## `may_attack` is true for one dummy at a time.
func think(delta: float, hero: Fighter, may_attack: bool) -> void:
	wish = Vector3.ZERO
	var way: Vector3 = hero.position - position
	way.y = 0.0
	_calm = 0.0 if state != Kind.FREE else _calm + delta
	if state != Kind.FREE:
		return
	if attacks and may_attack and hero.alive():
		_wait -= delta
		if way.length() > 2.1:
			wish = way.normalized() * 0.55
		elif _wait <= 0.0:
			_wait = REST
			begin(style()["chain"][0], way)
		else:
			face(way)
		return
	var back: Vector3 = home - position
	back.y = 0.0
	if back.length() > 0.25 and _calm > 1.4:
		wish = back.limit_length(1.0) * 0.6
	else:
		face(way)


## True while its attack is on the way but has not landed, for the warning over its head.
func winding_up() -> bool:
	return form != null and form.ms < float(form.windows[0]["from"])


func rise() -> void:
	super()
	position = home
