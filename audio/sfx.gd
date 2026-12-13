extends Node
## Autoloaded as "Sfx": plays the synthesized sound effects (assets/sfx, made by tools/gen_sfx.py)
## when game events happen, and the background music (assets/music, made by tools/gen_music.py).
## Each sound has a short cooldown so a swarm doesn't turn into noise.

const DIR := "res://assets/sfx/"
const VOICES := 8
## Minimum seconds between two plays of the same sound.
const COOLDOWN := {&"throw": 0.06, &"hit": 0.08, &"die": 0.08, &"infect": 0.06, &"burst": 0.15}

var enabled: bool = true
var music_enabled: bool = true

const MUSIC_DIR := "res://assets/music/"
const MUSIC_DB := -15.0
var _music: AudioStreamPlayer
var _music_tracks: Dictionary[StringName, AudioStream] = {}
var _music_track: StringName = &""
var _music_tween: Tween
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
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	add_child(_music)
	for track: String in ["menu", "attack", "defense"]:
		var path: String = MUSIC_DIR + track + ".wav"
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStreamWAV
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
			_music_tracks[StringName(track)] = stream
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
	var wanted: StringName = &""
	if enabled and music_enabled:
		wanted = (&"defense" if GameState.mode == &"defense" else &"attack") if GameState.in_match else &"menu"
	if wanted != _music_track:
		_switch_music(wanted)


## Fades the old track out and the new one in.
func _switch_music(track: StringName) -> void:
	_music_track = track
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	if _music.playing:
		_music_tween.tween_property(_music, "volume_db", -40.0, 0.6)
	_music_tween.tween_callback(func() -> void:
		_music.stop()
		if _music_tracks.has(track):
			_music.stream = _music_tracks[track]
			_music.volume_db = -40.0
			_music.play())
	if _music_tracks.has(track):
		_music_tween.tween_property(_music, "volume_db", MUSIC_DB, 1.2)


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
	if _music:
		_music.stop()
		_music.stream = null
	_music_tracks.clear()
	for p in _players:
		p.stop()
		p.stream = null
	_streams.clear()
