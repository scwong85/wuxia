class_name JsonText
## Writes JSON the way data/ is formatted: what fits on a line stays on one line. The tuning panel saves with
## it, so a changed number shows up as one changed line.

const WIDE: int = 100


static func write(value: Variant) -> String:
	return _write(value, 0) + "\n"


static func _write(value: Variant, depth: int) -> String:
	var short: String = _line(value)
	if short.length() + depth * 4 <= WIDE and depth > 0 or not (value is Dictionary or value is Array):
		return short
	var tabs: String = "\t".repeat(depth + 1)
	var parts: PackedStringArray = []
	if value is Dictionary:
		for key: String in value:
			parts.append("%s%s: %s" % [tabs, JSON.stringify(key), _write(value[key], depth + 1)])
	else:
		for item: Variant in value:
			parts.append(tabs + _write(item, depth + 1))
	var ends: String = "{}" if value is Dictionary else "[]"
	return ends[0] + "\n" + ",\n".join(parts) + "\n" + "\t".repeat(depth) + ends[1]


static func _line(value: Variant) -> String:
	if value is Dictionary:
		var parts: PackedStringArray = []
		for key: String in value:
			parts.append("%s: %s" % [JSON.stringify(key), _line(value[key])])
		return "{ %s }" % ", ".join(parts) if not parts.is_empty() else "{}"
	if value is Array:
		return "[%s]" % ", ".join((value as Array).map(_line))
	if value is float:
		return number(value)
	return JSON.stringify(value)


static func number(value: float) -> String:
	var short: float = snappedf(value, 0.001)
	return str(int(short)) if short == floorf(short) else str(short)
