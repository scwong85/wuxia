class_name QuestPage
## All quests: the main story with its chapter on the left, side quests and bounties on the right, and what is done.
## One of them can be followed: it then stands first on the screen.
## A second view holds the notes on the main story: what does not add up, and what the hero makes of it. See Notes.

const BEHIND: int = 3  ## so many steps that are done are still shown

static var on_notes: bool = false  ## the second view is open

var _book: Ledger


func _init(book: Ledger) -> void:
	_book = book


func show_in(hero: HeroRecord) -> void:
	var both: HBoxContainer = _book.columns()
	var sides: Array[VBoxContainer] = [Screen.column(both, 1.0, 8), Screen.column(both, 1.0, 8)]
	var views: HBoxContainer = Screen.row(sides[0], 10)
	for one: Array in [["Quests", false], ["Notes", true]]:
		var tab: Button = Screen.option(views, one[0], turn_to.bind(one[1]), on_notes == one[1])
		tab.name = one[0]
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on_notes:
		_notes(hero, sides)
	else:
		_quests(hero, sides[0], sides[1])


func turn_to(to_notes: bool) -> void:
	on_notes = to_notes
	_book.refresh()


## The newest chapter first, and in it everything in the order of the story.
func _notes(hero: HeroRecord, sides: Array[VBoxContainer]) -> void:
	Screen.words(sides[1], "What doesn't add up", 24, 1.0, PaperTheme.SEAL)
	var chapters: Array = Chapters.all().duplicate()
	chapters.reverse()
	var any: bool = false
	for chapter: Dictionary in chapters:
		var mine: Array[Dictionary] = Notes.of(hero).filter(func(note: Dictionary) -> bool: return note["chapter"] == chapter["id"])
		if mine.is_empty():
			continue
		Screen.words(sides[0], Chapters.title(chapter["id"]), 19, 0.9)
		Screen.words(sides[1], "", 19)
		any = true
		for i: int in mine.size():
			var card: VBoxContainer = Screen.slip(sides[0 if i < ceili(mine.size() / 2.0) else 1], 0.8)
			Screen.words(card, mine[i]["head"], 21, 1.0, PaperTheme.SEAL)
			Screen.words(card, mine[i]["fact"], 18)
			Screen.words(card, mine[i]["doubt"], 18, 1.0, Color("#33506f"))
	if not any:
		Screen.words(sides[0], "Nothing yet. What you hear and find for yourself is written down here.", 19, 0.8)


func _quests(hero: HeroRecord, left: VBoxContainer, right: VBoxContainer) -> void:
	var now: Array[String] = hero.story.in_order()
	Screen.words(left, "主线 Main story", 24, 1.0, PaperTheme.SEAL)
	if Chapters.of(hero) != "":
		Screen.words(left, Chapters.title(Chapters.of(hero)), 18, 0.8)
	var main: Array[String] = now.filter(Story.is_main)
	for id: String in main:
		_card(left, hero, id)
	if main.is_empty():
		Screen.words(left, "The main story waits further down the road.", 19, 0.8)
	Screen.words(right, "支线 Side quests", 24, 1.0, QuestList.SIDE)
	var side: Array[String] = now.filter(func(id: String) -> bool: return not Story.is_main(id))
	for id: String in side:
		_card(right, hero, id)
	for one: Dictionary in hero.bounties:
		var card: VBoxContainer = Screen.slip(right, 0.7)
		Screen.words(card, "%s · %s" % [Words.say("Bounty"), Bounties.about(one["kind"])["name"]], 21)
		Screen.words(card, Bounties.text(one, hero) if not Bounties.ready(one, hero) else "Done. Any notice board pays you.", 18, 1.0, PaperTheme.GOOD if Bounties.ready(one, hero) else PaperTheme.INK)
	if side.is_empty() and hero.bounties.is_empty():
		Screen.words(right, "No side quest yet. People with a red sign have something to say.", 19, 0.8)
	_done(left, hero, true)
	_done(right, hero, false)


func _card(to: Node, hero: HeroRecord, id: String) -> void:
	var about: Dictionary = World.task(id)
	var card: VBoxContainer = Screen.slip(to, 0.7)
	Screen.words(card, about["name"], 23, 1.0, PaperTheme.SEAL if Story.is_main(id) else PaperTheme.INK)
	Screen.words(card, about["about"], 17, 0.8)
	for text: String in hero.story.steps_behind(id).slice(-BEHIND):
		Screen.words(card, "✓ " + text, 16, 0.55)
	Screen.words(card, "→ " + hero.story.step_text(id), 19)
	var foot: HBoxContainer = Screen.row(card, 10)
	var where: Vector3 = _book.game.quest_spot(id)
	var said: String = ""
	if about.has("area") and about["area"] != _book.game.area():
		said = Words.say("In %s") % World.area(about["area"])["name"]
	elif where != Vector3.INF:
		said = Words.say("%d m away") % roundi(where.distance_to(_book.game.hero.position))
	Screen.words(foot, said, 16, 0.7)
	if hero.story.tasks.size() > 1:
		var first: bool = hero.story.leading() == id
		Screen.option(foot, "Followed" if first else "Follow this one", func() -> void:
			hero.story.follows = id
			_book.game.save()
			_book.refresh(), first)


func _done(to: Node, hero: HeroRecord, main: bool) -> void:
	var over: Array = Array(hero.story.done).filter(func(id: String) -> bool: return Story.is_main(id) == main)
	if not over.is_empty():
		Screen.words(to, Words.say("Done: %s") % Words.say(", ").join(over.map(func(id: String) -> String: return World.task(id)["name"])), 17, 0.7)
