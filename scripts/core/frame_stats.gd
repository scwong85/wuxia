class_name FrameStats
## Keeps the times between recent frames, in milliseconds, and sums them up.

const LATE_MS: float = 25.0  ## At 60 fps a frame this long means at least one was missed.

var size: int
var _times: PackedFloat32Array = []
var _next: int = 0


func _init(kept: int = 300) -> void:
	size = kept


func add(ms: float) -> void:
	if _times.size() < size:
		_times.append(ms)
	else:
		_times[_next] = ms
		_next = (_next + 1) % size


func clear() -> void:
	_times.clear()
	_next = 0


func count() -> int:
	return _times.size()


## The last `amount` times, oldest first.
func recent(amount: int) -> PackedFloat32Array:
	var ordered: PackedFloat32Array = _times.slice(_next) + _times.slice(0, _next)
	return ordered.slice(maxi(ordered.size() - amount, 0))


func average() -> float:
	var total: float = 0.0
	for ms: float in _times:
		total += ms
	return total / maxf(_times.size(), 1.0)


func worst() -> float:
	var most: float = 0.0
	for ms: float in _times:
		most = maxf(most, ms)
	return most


## The time that `share` (0..1) of all frames stay under.
func percentile(share: float) -> float:
	if _times.is_empty():
		return 0.0
	var sorted: PackedFloat32Array = _times.duplicate()
	sorted.sort()
	return sorted[clampi(ceili(share * sorted.size()) - 1, 0, sorted.size() - 1)]


func fps() -> float:
	return 1000.0 / maxf(average(), 0.001)


func late_share() -> float:
	var late: int = 0
	for ms: float in _times:
		late += int(ms > LATE_MS)
	return late / maxf(_times.size(), 1.0)


## "Holds 60 fps": the average is there, and at most 1 frame in 100 comes late.
func holds_60() -> bool:
	return count() > 0 and fps() >= 58.0 and late_share() <= 0.01
