class_name FightSound
extends Node
## Plays the sounds from assets/sounds. Several can overlap, and the same one is never repeated exactly.

const NAMES: PackedStringArray = ["swing_blade", "swing_blade_heavy", "swing_fist", "swing_fist_heavy", "contact_blade", "contact_fist", "contact_iron", "swing_pole", "swing_pole_heavy", "contact_pole", "swing_needle", "swing_needle_heavy", "contact_needle",
	"body", "body_heavy", "parry", "break", "finisher", "dodge", "swap", "burst", "shatter", "charge", "dry", "land", "splash", "dragon", "drink", "goose"]
const VOICES: int = 16
const APART: float = 0.03  ## seconds before the same sound may start again, so a crowd is not deafening

var _sounds: Dictionary[String, AudioStream] = {}
var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last: Dictionary[String, float] = {}


func _ready() -> void:
	for id: String in NAMES:
		_sounds[id] = load("res://assets/sounds/%s.wav" % id)
	for id: String in StyleData.player_styles():
		_sounds["style_" + id] = load("res://assets/sounds/style_%s.wav" % id)
	for i: int in VOICES:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func knows(id: String) -> bool:
	return _sounds.has(id)


func play(id: String, decibels: float = 0.0, pitch: float = 1.0) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _last.get(id, -1.0) < APART:
		return
	_last[id] = now
	var voice: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _sounds[id]
	voice.volume_db = decibels
	voice.pitch_scale = pitch * randf_range(0.93, 1.07)
	voice.play()
