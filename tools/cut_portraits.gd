extends SceneTree
## Cuts the sheets in art/source/portraits into the six faces of each person: assets/portraits/wenren_calm.webp and so on.
## Usage: godot --headless -s tools/cut_portraits.gd [-- wenren yan]   Then `godot --headless --import`. See docs/portraits-plan.md.
## A sheet has three columns and two rows on one flat colour. Paper is what can be reached from the edge without crossing a line of the
## brush. Below the shoulders everything between the two outer lines belongs to the clothes, because sheets let them fade away there.

const FROM: String = "res://art/source/portraits"
const TO: String = "res://assets/portraits"
const MOODS: PackedStringArray = ["calm", "warm", "stern", "worried", "sad", "startled"]  ## as in Portrait, which cannot be named in a script that runs by itself
const SIDE: int = 512
const HEAD_TOP: int = 14  ## where the highest hair is in the finished picture
const TALL: float = 496.0  ## from there to the lower edge
const NEAR: float = 0.075  ## as close to the paper as this is paper
const POCKET: float = 0.06  ## paper that is caught between strands of hair is as close to the paper as this
const LOOSE_HAIR: PackedStringArray = ["yan", "woman", "shu"]  ## only with them: white cloth, brows and eyes look like paper too
const DEEP: int = 45  ## and no farther than this from the outside
const LINE: float = 0.43  ## as dark as this is a line


func _init() -> void:
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for file: String in DirAccess.get_files_at(FROM):
		var who: String = file.get_basename()
		if not file.get_extension() in ["png", "jpg", "webp"] or not wanted.is_empty() and not who in wanted:
			continue
		var sheet: Image = Image.load_from_file(ProjectSettings.globalize_path(FROM.path_join(file)))
		sheet.convert(Image.FORMAT_RGBA8)
		var cell: Vector2i = Vector2i(sheet.get_width() / 3, sheet.get_height() / 2)
		var cut: Array[Image] = []
		var foots: PackedInt32Array = []
		var boxes: Array[Rect2i] = []
		for i: int in 6:
			var one: Image = sheet.get_region(Rect2i(Vector2i(i % 3, i / 3) * cell, cell))
			var box: Rect2i = _free(one, who in LOOSE_HAIR)
			cut.append(one)
			boxes.append(box)
			foots.append(box.size.y)
		# All six at one size, so that only the face changes and not the distance.
		var high: int = Array(foots).min()
		var broad: int = 0
		for i: int in 6:
			broad = maxi(broad, cut[i].get_region(Rect2i(0, boxes[i].position.y, cell.x, high)).get_used_rect().size.x)
		var least: float = minf(TALL / high, (SIDE - 4.0) / broad)  # somebody very broad must not lose a shoulder
		for i: int in 6:
			var middle: int = _middle(cut[i], boxes[i].position.y, high)
			var wide: int = roundi(SIDE / least)
			var piece: Image = Image.create_empty(wide, wide, false, Image.FORMAT_RGBA8)
			piece.blit_rect(cut[i], Rect2i(middle - wide / 2, boxes[i].position.y, wide, high), Vector2i(maxi(0, wide / 2 - middle), wide - high))
			piece.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
			piece.fix_alpha_edges()
			piece.save_webp(ProjectSettings.globalize_path("%s/%s_%s.webp" % [TO, who, MOODS[i]]), true, 0.92)
		print("%s: cells of %d x %d, %d high, %.2f times larger" % [who, cell.x, cell.y, high, least])
	quit()


## Takes the paper away and says where the person is.
func _free(one: Image, loose: bool) -> Rect2i:
	var size: Vector2i = one.get_size()
	# Paper is not the same everywhere: some sheets are darker at their corners. It is measured at both ends of every row.
	var papers: PackedColorArray = []
	for y: int in size.y:
		for from: int in [2, size.x - 5]:
			var sum: Color = Color(0, 0, 0, 0)
			var near: int = 0
			for v: int in range(maxi(0, y - 6), mini(size.y, y + 7)):
				for u: int in 3:
					sum += one.get_pixel(from + u, v)
					near += 1
			papers.append(sum / near)
	var paper_at: Callable = func(i: int) -> Color: return papers[i / size.x * 2].lerp(papers[i / size.x * 2 + 1], float(i % size.x) / size.x)
	var off: PackedFloat32Array = []
	off.resize(size.x * size.y)
	for i: int in off.size():
		var c: Color = one.get_pixel(i % size.x, i / size.x)
		var paper: Color = paper_at.call(i)
		off[i] = maxf(maxf(absf(c.r - paper.r), absf(c.g - paper.g)), absf(c.b - paper.b))
	# The lower edge: where both outer lines of the clothes still run.
	var spans: Dictionary[int, Vector2i] = {}
	for y: int in size.y:
		var span: Vector2i = Vector2i(-1, -1)
		for x: int in range(3, size.x - 3):
			if one.get_pixel(x, y).get_luminance() < LINE:
				span = Vector2i(x if span.x < 0 else span.x, x)
		if span.x >= 0:
			spans[y] = span
	var rows: Array = spans.keys()
	var top: int = rows[0]
	var widest: int = 0
	for y: int in rows:
		widest = maxi(widest, spans[y].y - spans[y].x)
	var foot: int = rows[-1]
	while foot > top and (not spans.has(foot) or spans[foot].y - spans[foot].x < widest * 0.93):
		foot -= 1
	var shoulder: int = foot - roundi((foot - top) * 0.16)
	var is_paper: PackedByteArray = []
	is_paper.resize(off.size())
	var open: PackedInt32Array = []
	for x: int in size.x:
		open.append(x)
	for y: int in size.y:
		open.append_array([y * size.x, y * size.x + size.x - 1])
	while not open.is_empty():
		var i: int = open[-1]
		open.remove_at(open.size() - 1)
		var x: int = i % size.x
		var y: int = i / size.x
		if is_paper[i] or off[i] > NEAR or y > foot or y > shoulder and spans.has(y) and x >= spans[y].x and x <= spans[y].y:
			continue
		is_paper[i] = 1
		if x > 0: open.append(i - 1)
		if x < size.x - 1: open.append(i + 1)
		if y > 0: open.append(i - size.x)
		if y < size.y - 1: open.append(i + size.x)
	if loose:
		_empty_pockets(is_paper, off, size, top, foot, shoulder)
	_drop_specks(one, is_paper, size)
	for i: int in off.size():
		var at: Vector2i = Vector2i(i % size.x, i / size.x)
		var paper: Color = paper_at.call(i)
		if is_paper[i] or at.y > foot:
			one.set_pixelv(at, Color(paper, 0.0))
			continue
		# A soft line: as much of the paper as is mixed into its rim goes away.
		var rim: bool = false
		for way: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2)]:
			var near: Vector2i = at + way
			rim = rim or Rect2i(Vector2i.ZERO, size).has_point(near) and is_paper[near.y * size.x + near.x] == 1
		if rim:
			var c: Color = one.get_pixelv(at)
			var share: float = clampf(off[i] / 0.5, 0.0, 1.0)
			if share < 1.0:
				var less: float = maxf(share, 0.08)
				one.set_pixelv(at, Color(clampf((c.r - paper.r * (1.0 - less)) / less, 0, 1), clampf((c.g - paper.g * (1.0 - less)) / less, 0, 1), clampf((c.b - paper.b * (1.0 - less)) / less, 0, 1), share))
	return Rect2i(0, top, size.x, foot - top + 1)


## Stains of the paper: whatever lies by itself and has no dark line in it.
func _drop_specks(one: Image, is_paper: PackedByteArray, size: Vector2i) -> void:
	var seen: PackedByteArray = is_paper.duplicate()
	for i: int in seen.size():
		if seen[i]:
			continue
		var whole: PackedInt32Array = [i]
		seen[i] = 1
		var place: int = 0
		var darkest: float = 1.0
		while place < whole.size():
			var at: int = whole[place]
			place += 1
			darkest = minf(darkest, one.get_pixel(at % size.x, at / size.x).get_luminance())
			for to: int in [at - 1, at + 1, at - size.x, at + size.x]:
				if to >= 0 and to < seen.size() and not seen[to]:
					seen[to] = 1
					whole.append(to)
		if darkest > 0.6:
			for at: int in whole:
				is_paper[at] = 1


## Takes out the paper between strands of hair at the rim. What is white in the face and at the neck stays.
func _empty_pockets(is_paper: PackedByteArray, off: PackedFloat32Array, size: Vector2i, top: int, foot: int, shoulder: int) -> void:
	var far: PackedInt32Array = []  # steps from the outside
	far.resize(off.size())
	far.fill(999)
	var now: PackedInt32Array = []
	for i: int in off.size():
		if is_paper[i]:
			far[i] = 0
			now.append(i)
	for step: int in range(1, DEEP + 1):
		var next: PackedInt32Array = []
		for i: int in now:
			for to: int in [i - 1, i + 1, i - size.x, i + size.x]:
				if to >= 0 and to < off.size() and far[to] == 999:
					far[to] = step
					next.append(to)
		now = next
	var seen: PackedByteArray = []
	seen.resize(off.size())
	var high: int = foot - top
	for i: int in off.size():
		if seen[i] or is_paper[i] or off[i] > POCKET or i / size.x >= shoulder:
			continue
		var whole: PackedInt32Array = [i]
		seen[i] = 1
		var place: int = 0
		var deepest: int = 0
		var inner: int = size.x
		var lowest: int = 0
		while place < whole.size():
			var at: int = whole[place]
			place += 1
			deepest = maxi(deepest, far[at])
			inner = mini(inner, absi(at % size.x - size.x / 2))
			lowest = maxi(lowest, at / size.x)
			for to: int in [at - 1, at + 1, at - size.x, at + size.x]:
				if to >= 0 and to < off.size() and not seen[to] and not is_paper[to] and off[to] <= POCKET:
					seen[to] = 1
					whole.append(to)
		if whole.size() > 14 and deepest <= DEEP and (inner > high * 0.17 or lowest < top + high * 0.3):
			for at: int in whole:
				is_paper[at] = 1


## The middle of the shoulders, which don't move when the head does.
func _middle(one: Image, top: int, high: int) -> int:
	var from: int = one.get_width()
	var to: int = 0
	for y: int in range(top + roundi(high * 0.8), top + high):
		for x: int in one.get_width():
			if one.get_pixel(x, y).a > 0.5:
				from = mini(from, x)
				to = maxi(to, x)
	return (from + to) / 2
