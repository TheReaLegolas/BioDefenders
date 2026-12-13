extends Node
## Autoloaded as "Sfx": plays the synthesized sound effects (assets/sfx, made by tools/gen_sfx.py)
## when game events happen. Each sound has a short cooldown so a swarm doesn't turn into noise.

const DIR := "res://assets/sfx/"
const VOICES := 8
## Minimum seconds between two plays of the same sound.
const COOLDOWN := {&"throw": 0.06, &"hit": 0.08, &"die": 0.08, &"infect": 0.06, &"burst": 0.15}

var enabled: bool = true
var _streams: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played: Dictionary[StringName, float] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)
	for name: String in ["throw", "whistle", "infect", "hit", "die", "card", "capture", "lost", "cough", "fever",
			"antibiotic", "win", "loss", "burst", "wash"]:
		var path: String = DIR + name + ".wav"
		if ResourceLoader.exists(path):
			_streams[StringName(name)] = load(path)
	EventBus.unit_thrown.connect(func(_u: Node, _f: StringName) -> void: play(&"throw"))
	EventBus.cell_infected.connect(func(_c: Node, _f: StringName) -> void: play(&"infect"))
	EventBus.cell_burst.connect(func(_c: Node, _f: StringName) -> void: play(&"burst"))
	EventBus.unit_died.connect(func(c: Combatant, _i: DamageInfo) -> void:
		play(&"die" if c.team == UnitTags.Team.RED else &"hit"))
	EventBus.card_shown.connect(func(_id: StringName) -> void: play(&"card"))
	EventBus.region_captured.connect(func(_id: StringName) -> void:
		play(&"lost" if GameState.mode == &"defense" else &"capture"))
	EventBus.region_lost.connect(func(_id: StringName) -> void:
		play(&"capture" if GameState.mode == &"defense" else &"lost"))
	EventBus.cough.connect(func(_r: StringName) -> void: play(&"cough"))
	EventBus.fever_started.connect(func() -> void: play(&"fever"))
	EventBus.antibiotic_given.connect(func() -> void: play(&"antibiotic"))
	EventBus.match_ended.connect(func(result: StringName, reason: StringName) -> void:
		if reason != &"gave_up":
			play(&"win" if result == &"win" or result == &"sepsis" else &"loss"))


func _process(_delta: float) -> void:
	if GameState.in_match and Input.is_action_just_pressed("whistle"):
		play(&"whistle")


func play(sound: StringName) -> void:
	if not enabled or not _streams.has(sound):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_played.get(sound, -10.0) < float(COOLDOWN.get(sound, 0.0)):
		return
	_last_played[sound] = now
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound]
	p.play()


func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null
	_streams.clear()
