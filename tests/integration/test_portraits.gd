extends GutTest
## Faces beside what people say: only beside what is really said, and never in the way.

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1200, 554), Vector2i(985, 554)]


func after_each() -> void:
	Words.use("zh")
	Settings.on_touch = false


func _texts(from: Variant, all: Dictionary) -> void:
	if from is String:
		all[from.trim_prefix("~")] = true
	elif from is Array or from is Dictionary:
		for one: Variant in from if from is Array else from.values():
			_texts(one, all)


func test_every_mood_belongs_to_words_of_the_game() -> void:
	var all: Dictionary = {}
	for file: String in ["world", "zones"]:
		_texts(JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % file)), all)
	var code: String = ""
	for file: String in ["ferry_fight", "mat_beat", "stuck_boat", "overheard"]:
		code += FileAccess.get_file_as_string("res://scripts/%s.gd" % file)
	var seen: Dictionary = {}
	for mood: String in StyleData.portraits()["moods"]:
		assert_true(Portrait.MOODS.has(mood) or mood in ["taken", "told"], mood)
		for text: String in StyleData.portraits()["moods"][mood]:
			assert_true(all.has(text) or code.contains(text), "nobody says: " + text)
			assert_false(seen.has(text), "two moods: " + text)
			seen[text] = true


func test_everybody_important_has_at_least_a_silhouette() -> void:
	var people: Dictionary = StyleData.portraits()["people"]
	for id: String in people:
		assert_true(StyleData.world()["people"].has(id), id)
		assert_true(ResourceLoader.exists("%s%s_shade.webp" % [Portrait.FOLDER, people[id]]), id)
	for who: String in LookPage.PEOPLE:
		assert_true(ResourceLoader.exists("%s%s_shade.webp" % [Portrait.FOLDER, who]), who)


func test_figures_wear_what_their_portraits_wear() -> void:
	for who: Array in [["m_jiu", "Hat_Hood"], ["mender", "Hat_Cap"], ["aunt", "Hat_Kerchief"]]:
		var person: Dictionary = World.person(who[0])
		var parts: PackedStringArray = Outfit.names(Appearance.of_person(person), Appearance.worn_by(person))
		assert_has(parts, who[1])
		for part: String in parts:
			assert_false(part.begins_with("Hair_"), "%s brings the hair below it" % who[1])
		assert_not_null(Outfit.mesh(Appearance.of_person(person), Appearance.worn_by(person), Color.GRAY))


func test_everybody_has_all_six_faces() -> void:
	for who: String in Array(StyleData.portraits()["people"].values()) + Array(LookPage.PEOPLE):
		for mood: String in Portrait.MOODS:
			assert_true(ResourceLoader.exists("%s%s_%s.webp" % [Portrait.FOLDER, who, mood]), "%s, %s" % [who, mood])


func test_only_what_is_said_has_a_face() -> void:
	for which: String in Words.LANGUAGES:
		Words.use(which)
		var wenren: String = World.person("m_wenren")["name"]
		assert_eq(Portrait.of(wenren, "Up you come. We won't put that part in the book."), PackedStringArray(["wenren", "warm"]), which)
		assert_eq(Portrait.of(wenren, Words.say("Up you come. We won't put that part in the book."))[1], "warm", which)
		assert_eq(Portrait.of(wenren, "Something nobody has given a mood to."), PackedStringArray(["wenren", "calm"]), which)
		assert_eq(Portrait.of("", "“I know what it was,” said Master Wenren.").size(), 0, "told without a name")
		assert_eq(Portrait.of(wenren, "“I know what it was,” said Master Wenren.").size(), 0, "told, although it is about him")
		assert_eq(Portrait.of(World.person("noodles")["name"], "Noodles!").size(), 0, "not everybody has one")
		assert_eq(Portrait.of(World.person("shu_voice")["name"], "“Why, yours.”"), PackedStringArray(["shu", "taken"]), which)
	var hero: HeroRecord = HeroRecord.begin("Test", 0, "")
	hero.appearance = Appearance.hero(1)
	assert_eq(Portrait.of("Test", "STAND!", hero)[0], "woman")


func test_a_missing_picture_never_stops_the_game() -> void:
	var one: Portrait = add_child_autofree(Portrait.new())
	one.face("wenren", "sad")
	assert_true(one.visible and one._real)
	one.face("huo", "sad")
	assert_true(one.visible, "a silhouette")
	one.face("nobody", "sad")
	assert_false(one.visible)
	for who: String in ["wenren", "huo", "shi", "jiu", "shen", "yan", "aunt", "shu", "mender", "man", "woman"]:
		for mood: String in Portrait.MOODS + PackedStringArray(["taken"]):
			one.face(who, mood)
	assert_lte(Portrait._kept.size(), Portrait.KEPT)


func test_the_longest_words_fit_beside_the_faces() -> void:
	var longest: Dictionary = {}
	for mood: String in StyleData.portraits()["moods"]:
		for text: String in StyleData.portraits()["moods"][mood]:
			if mood != "told":
				longest[text] = Words.say(text).length()
	for which: String in Words.LANGUAGES:
		Words.use(which)
		var all: Array = longest.keys()
		all.sort_custom(func(a: String, b: String) -> bool: return Words.say(a).length() > Words.say(b).length())
		for size: Vector2i in SIZES:
			Settings.on_touch = size.y < 700
			var view: SubViewport = add_child_autofree(SubViewport.new())
			view.size = size
			var talk: TalkPanel = TalkPanel.new()
			view.add_child(talk)
			talk.hero = func() -> String: return "man"
			for text: String in all.slice(0, 3):
				for answers: Dictionary[String, Callable] in [{} as Dictionary[String, Callable], {"How come it doesn't have to be hard for me?": talk.cancel, "Then let's get some sleep.": talk.cancel} as Dictionary[String, Callable]]:
					talk.say(World.person("m_huo")["name"], text, answers)
					for i: int in 4:
						await wait_process_frames(1)
					var what: String = "%s %s: %s" % [which, size, text.left(20)]
					var whole: Rect2 = Rect2(Vector2.ZERO, size)
					var box: Rect2 = Rect2(talk.position, talk.size * talk.scale)
					assert_true(talk._speaker.visible, what)
					assert_eq(talk._listener.visible, not answers.is_empty(), "the hero, " + what)
					for one: Portrait in [talk._speaker, talk._listener]:
						if one.visible:
							var face: Rect2 = Rect2(one.position, one.size)
							assert_true(whole.grow(-14).encloses(face), "%s is at %s, %s" % [one.who, face, what])
							assert_lte(face.intersection(box).size.x, TalkPanel.OVER + 1.0, what)
					assert_true(whole.encloses(box), "%s %s" % [box, what])
					assert_lte(talk.rows.size.y, talk._scroll.size.y + 1.0, "nobody has to scroll, " + what)
					talk.hush()


func test_the_words_come_first_on_a_small_screen() -> void:
	Settings.on_touch = true
	for wide: int in [820, 700, 520]:
		var view: SubViewport = add_child_autofree(SubViewport.new())
		view.size = Vector2i(wide, 460)
		var talk: TalkPanel = TalkPanel.new()
		view.add_child(talk)
		talk.hero = func() -> String: return "woman"
		talk.say(World.person("m_huo")["name"], "Then I'll crawl!", {"Go on": talk.cancel} as Dictionary[String, Callable])
		await wait_process_frames(4)
		assert_false(talk._listener.visible, "the hero's face goes first, %d" % wide)
		assert_eq(talk._speaker.visible, wide > 520, "then the other one, %d" % wide)
		assert_true(Rect2(0, 0, wide, 460).encloses(Rect2(talk.position, talk.size * talk.scale)), str(wide))


func test_the_people_look_as_the_story_says() -> void:
	for id: String in ["suhe", "lib_doctor", "piergirl", "boatwife", "shuang", "aunt", "m_jiu"]:
		var look: Dictionary = Appearance.of_person(World.person(id))
		assert_eq([look["gender"], look["beard"]], [1, 0], id)
	for id: String in ["boatman", "boy", "feng", "rowlock", "gao", "postkeeper", "zhu", "farmer_a", "swapkid", "brickmaker", "four_husbands", "player", "m_wenren", "m_huo", "mender"]:
		assert_eq(Appearance.of_person(World.person(id))["gender"], 0, id)


func test_an_old_hero_keeps_their_face_until_they_choose() -> void:
	var old: Dictionary = Appearance.tidy({"gender": 1, "face": 2, "skin": 4, "hair": 4, "dye": 3})
	assert_false(Appearance.is_hero(old, 1))
	var made: Dictionary = Appearance.with_face_of(old, 1)
	assert_true(Appearance.is_hero(made, 1))
	assert_eq(made["dye"], 3, "the clothes stay")
	var page: Screen = add_child_autofree(Screen.new())
	var looks: LookPage = LookPage.new(page)
	looks.fresh = false
	looks.look = old.duplicate()
	looks.open("body")
	assert_eq(looks.look, old, "looking at the page changes nobody")
	(page.find_children("woman", "Button", true, false)[0] as Button).pressed.emit()
	await wait_process_frames(2)
	assert_true(Appearance.is_hero(looks.look, 1))
	(page.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return Words.say(one.text) == Words.say("Keep the face I have"))[0] as Button).pressed.emit()
	await wait_process_frames(2)
	assert_eq(looks.look, old, "and back again")
