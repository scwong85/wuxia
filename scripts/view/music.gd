class_name Music
extends Node
## Music and the sound of a place, from assets/music. The stage says every frame what fits; a new piece fades in over the old one.
## They are read when they are first needed, and the player can turn them off apart from the sounds of a fight.

const TRACKS: PackedStringArray = ["calm", "road", "fight", "boss"]
## Which file belongs to a name. Placeholders given by the author: one piece for every place and one for every fight, until the final music is chosen.
const PIECES: Dictionary[String, String] = {"calm": "valley", "road": "valley", "fight": "battle", "boss": "battle"}
const AIRS: PackedStringArray = ["water", "birds", "wind", "bamboo"]
const FADE: float = 1.6  ## seconds
const LEVELS: Dictionary[String, float] = {"music": -9.0, "air": -15.0}  ## decibels at the usual setting

var _now: Dictionary[String, String] = {"music": "", "air": ""}
var _voices: Dictionary[String, AudioStreamPlayer] = {}  ## file -> its player, kept so that a piece goes on where it was
var _loud: Dictionary[AudioStreamPlayer, float] = {}  ## 0 to 1


static func file_of(id: String) -> String:
	return "res://assets/music/%s.ogg" % PIECES.get(id, id)


static func has(kind: String, id: String) -> bool:
	return (TRACKS if kind == "music" else AIRS).has(id)


## What is heard now. "" is silence.
func want(track: String, air: String) -> void:
	_now["music"] = track
	_now["air"] = air


func playing(kind: String) -> String:
	return _now[kind]


func _process(delta: float) -> void:
	var setting: float = clampf(float(Settings.kept("music", 0.7)), 0.0, 1.0)
	var wanted: Array[AudioStreamPlayer] = []
	for kind: String in _now:
		if _now[kind] != "" and setting > 0.0:
			wanted.append(_voice(kind, _now[kind]))
	for id: String in _voices:
		var voice: AudioStreamPlayer = _voices[id]
		var there: float = move_toward(_loud[voice], 1.0 if wanted.has(voice) else 0.0, delta / FADE)
		_loud[voice] = there
		if there <= 0.0:
			if voice.playing:
				voice.stream_paused = true
			continue
		voice.stream_paused = false
		if not voice.playing:
			voice.play()
		voice.volume_db = LEVELS[id.get_slice("/", 0)] + linear_to_db(there * setting / 0.7)


func _voice(kind: String, id: String) -> AudioStreamPlayer:
	id = PIECES.get(id, id)  # one piece for two names simply goes on
	var file: String = "%s/%s" % [kind, id]
	if not _voices.has(file):
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load(file_of(id))
		stream.loop = true
		voice.stream = stream
		add_child(voice)
		_voices[file] = voice
		_loud[voice] = 0.0
	return _voices[file]
