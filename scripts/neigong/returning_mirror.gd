extends InnerArt
## 回镜功: harm strikes back at whoever dealt it. A perfect dash raises a mirror that turns the next blow away by itself.

const REACH: float = 3.2
const RESTS: float = 10.0  ## or every second blow of a duel would turn itself away

var _left: float = 0.0
var _turns: int = 0
var _answer: bool = false
var _rest: float = 0.0  ## seconds until it can be raised again


func thorns() -> float:
	return float(rule["thorns"]) * might()


func turned_away(what: String) -> void:
	if what == "parry" and _rest <= 0.0:
		_rest = RESTS
		_raise()


func _raise() -> void:
	_left = float(rule["holds"])
	_turns = int(rule["turns"])
	who.show_art("mirror", who.position, who.facing(), 1.0)


## The blow that arrives now is turned away without a dash.
func turns() -> bool:
	if _turns <= 0:
		return false
	_turns -= 1
	_answer = rule.has("answer")
	who.show_art("turned", who.position, who.facing(), 1.2)
	did()
	return true


func tick(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	_left = maxf(_left - delta, 0.0)
	if _left <= 0.0:
		_turns = 0
	if _answer:
		_answer = false
		who.show_art("back", who.position, who.facing(), REACH * 0.8)
		around(who.position, REACH, float(rule["answer"]) * might())


func stored() -> float:
	return _left / float(rule["holds"]) if _turns > 0 else 0.0


func marks() -> int:
	return _turns


func release(at: Vector3, _way: Vector3, share: float) -> void:
	_raise()
	around(at, REACH, 0.45 * share)
