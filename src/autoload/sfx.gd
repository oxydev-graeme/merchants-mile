extends Node
## Sound effects and ambience. Sounds are found by convention, like art:
##   audio/<id>.ogg or audio/<id>.wav   (drop a file in to replace a sound; see docs/AUDIO.md)
##   audio/<id>_1.ogg, <id>_2.ogg ...    variations: one is picked at random per play
## Missing files fall back to a sound synthesised here, so the game is never silent and never
## blocked on assets. Listens to Events for game sounds; entities call Sfx.play() for their own
## (footsteps, swings). Volumes live in config.json "audio".

const AUDIO_DIR := "res://audio/"
const RATE := 22050
const POOL_SIZE := 12
## Sounds that must not stack up: id -> minimum seconds between plays.
const COOLDOWN := {"alert": 3.0, "hurt": 0.25, "step": 0.08, "coin": 0.06, "chest": 0.08, "wingflap": 0.3}
const MAX_VARIANTS := 12

var muted := false
var sfx_volume := 1.0        ## 0..1, from Settings
var ambience_volume := 1.0   ## 0..1, from Settings
var _streams: Dictionary = {}   ## id -> AudioStream (loaded or synthesised)
var _variants: Dictionary = {}  ## id -> Array of AudioStream (files only; empty = none)
var _last_variant: Dictionary = {}  ## id -> index played last (no immediate repeats)
var rain_level := 0.0           ## 0..1, set by the weather layer: fades the rain loop
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played: Dictionary = {}
var _amb_day: AudioStreamPlayer
var _amb_night: AudioStreamPlayer
var _amb_rain: AudioStreamPlayer
var _room_player: AudioStreamPlayer
var _indoor_mix := 0.0
var room_style := ""
var _enabled := true
signal fire_audio_ready
var _fire_loader: Thread


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# No audio device in headless runs (tests, CI): skip playback but keep the API working.
	_enabled = DisplayServer.get_name() != "headless" and Content.cfg("audio.enabled", true) == true
	if not _enabled:
		return
	# Read the ignition variants and crackle before any campfires enter the scene.
	_fire_loader = Thread.new()
	if _fire_loader.start(_load_fire_audio, Thread.PRIORITY_LOW) != OK:
		_fire_loader = null
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	Events.trade_done.connect(func(_t, _g, _n, _total, _buy): play("coin"))
	Events.transport_changed.connect(_on_transport_changed)
	Events.toll_paid.connect(func(_a): play("coin"))
	Events.contraband_seized.connect(func(_u): play("hurt"))
	Events.player_damaged.connect(func(_a): play("hurt"))
	Events.player_died.connect(func(): play("death"))
	Events.mob_alerted.connect(func(id): play("alert_" + str(id) if has_file("alert_" + str(id)) else "alert", 0.0, 0.08, "alert"))
	Events.mob_hit.connect(func(_id): play("hit"))
	Events.rock_struck.connect(func(_t, broke, material):
		if material == "wood":
			play("creak" if broke else "chop")
		else:
			play("rubble" if broke else "chip"))
	Events.mob_killed.connect(func(_id, _p): play("mob_die"))
	Events.quest_completed.connect(func(_q): play("quest_done"))
	Events.quest_failed.connect(func(_q, _r): play("quest_failed"))
	Events.phase_changed.connect(_on_phase_changed)
	Events.structure_built.connect(func(t): play("ignite" if GameState.structure_def(t).has("fuel_good") else "build"))
	Events.structure_removed.connect(func(_t): play("dismantle"))
	Events.fire_fed.connect(func(_t): play("ignite", -3.0))
	Events.storage_changed.connect(func(_t): play("chest", -4.0))
	Events.item_picked_up.connect(func(_g, _n): play("pickup", -10.0, 0.12))
	_amb_day = _ambience_player("ambience_day")
	_amb_night = _ambience_player("ambience_night")
	_amb_rain = _ambience_player("ambience_rain") if has_file("ambience_rain") else null


func _on_transport_changed(id: String) -> void:
	if id != "":
		play("coin")


func _on_phase_changed(p: String) -> void:
	if p == "dawn":
		play("dawn")


func _load_fire_audio() -> Dictionary:
	# No scene or cache mutation on this thread. Publish both lists together.
	var sounds := {"ignite": _read_files("ignite"), "fire_loop": _read_files("fire_loop")}
	if sounds.ignite.is_empty():
		sounds["fallback"] = synth("ignite")
	return sounds


func fire_loading() -> bool:
	return _fire_loader != null


func _exit_tree() -> void:
	if _fire_loader:
		_fire_loader.wait_to_finish()


## Called by TradeWindow for the entire visit, including counter menus.
func set_room(style: String) -> void:
	if style == room_style:
		return
	room_style = style
	if not _enabled:
		return
	if _room_player:
		_room_player.stop()
		_room_player.queue_free()
		_room_player = null
	if style != "":
		_room_player = _ambience_player("ambience_room_" + style)


func _process(delta: float) -> void:
	if _fire_loader and not _fire_loader.is_alive():
		var sounds: Dictionary = _fire_loader.wait_to_finish()
		_fire_loader = null
		_variants.ignite = sounds.ignite
		_variants.fire_loop = sounds.fire_loop
		if sounds.has("fallback"):
			_streams.ignite = sounds.fallback
		fire_audio_ready.emit()
	if not _enabled or not GameState.has_game():
		return
	var dark := GameClock.darkness()
	var base := Content.cfg_f("audio.ambience_db", -16.0)
	_indoor_mix = move_toward(_indoor_mix, 1.0 if _room_player else 0.0, delta * 4)
	if _room_player:
		_room_player.volume_db = _fade_db(base, _indoor_mix)
	_amb_day.volume_db = _fade_db(base, (1.0 - dark) * (1.0 - _indoor_mix))
	_amb_night.volume_db = _fade_db(base, dark * (1.0 - _indoor_mix))
	if _amb_rain:
		_amb_rain.volume_db = _fade_db(base + Content.cfg_f("audio.rain_db", 4.0), rain_level * (1.0 - 0.72 * _indoor_mix))


func _fade_db(base: float, amount: float) -> float:
	var a := amount * ambience_volume
	return -80.0 if muted or a <= 0.01 else base + linear_to_db(a)


func _ambience_player(id: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream_for(id)
	p.volume_db = -80.0
	add_child(p)
	p.play()
	return p


## Play a one-shot sound. `pitch_jitter` randomises pitch a little so repeats don't drone.
## `group` shares a cooldown between ids (all creature alerts count as "alert").
func play(id: String, volume_db: float = 0.0, pitch_jitter: float = 0.06, group: String = "") -> void:
	if not _enabled or muted or sfx_volume <= 0.01:
		return
	if id == "ignite" and fire_loading():
		await fire_audio_ready
		if muted or sfx_volume <= 0.01:
			return
	var key := group if group != "" else id
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_played.get(key, -99.0)) < float(COOLDOWN.get(key, 0.0)):
		return
	_last_played[key] = now
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _pick(id)
	p.volume_db = Content.cfg_f("audio.sfx_db", -6.0) + volume_db + linear_to_db(sfx_volume)
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


## A footstep on a surface (tiles.json "step": grass, dirt, stone, wood, sand, water, leaves):
## audio/step_<surface>_N if there are files for it, else the generic step.
func play_step(surface: String, volume_db: float = 0.0) -> void:
	var id := "step_" + surface
	play(id if surface != "" and has_file(id) else "step", volume_db, 0.08, "step")


## Thunder after a lightning flash: the further the strike, the later and quieter the roll.
func thunder() -> void:
	if not _enabled:
		return
	var delay := randf_range(0.15, 3.0)
	get_tree().create_timer(delay).timeout.connect(func(): play("thunder", lerpf(1.0, -9.0, delay / 3.0), 0.08))


## A looping positional player for a sound (e.g. a campfire's crackle), or null if there is no
## file for it (no synth fallback: a placeholder loop would only be noise).
func positional_loop(id: String, max_distance: float = 140.0) -> AudioStreamPlayer2D:
	if not _enabled or not has_file(id):
		return null
	var s := stream_for(id)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	var p := AudioStreamPlayer2D.new()
	p.stream = s
	p.max_distance = max_distance
	p.attenuation = 1.6
	p.volume_db = Content.cfg_f("audio.sfx_db", -6.0) + Content.cfg_f("audio.fire_db", -4.0)
	p.autoplay = true
	return p


## True if audio/<id>.ogg|.wav or variations of it exist.
func has_file(id: String) -> bool:
	return not _variant_list(id).is_empty()


func _variant_list(id: String) -> Array:
	if _variants.has(id):
		return _variants[id]
	_variants[id] = _read_files(id)
	return _variants[id]


func _read_files(id: String) -> Array:
	var list: Array = []
	var base := _load_file(id)
	if base:
		list.append(base)
	for i in range(1, MAX_VARIANTS + 1):
		var s := _load_file("%s_%d" % [id, i])
		if s == null:
			break
		list.append(s)

	return list


## A random variation (never the same one twice running), or the single/synth stream.
func _pick(id: String) -> AudioStream:
	var list := _variant_list(id)
	if list.size() <= 1:
		return stream_for(id)
	var i := randi() % list.size()
	if i == int(_last_variant.get(id, -1)):
		i = (i + 1) % list.size()
	_last_variant[id] = i
	return list[i]


func toggle_mute() -> void:
	muted = not muted
	Settings.values["muted"] = muted
	Settings.save()
	Events.message.emit("Sound off." if muted else "Sound on.")


## The stream for an id: a file from audio/ if there is one, else a synthesised placeholder.
func stream_for(id: String) -> AudioStream:
	if _streams.has(id):
		return _streams[id]
	var list := _variant_list(id)
	var s: AudioStream = list[0] if not list.is_empty() else null
	if s == null:
		s = synth(id)
	_streams[id] = s
	return s


func _load_file(id: String) -> AudioStream:
	for ext: String in ["ogg", "wav"]:
		var path := AUDIO_DIR + id + "." + ext
		var s: AudioStream = null
		if ResourceLoader.exists(path):
			s = load(path)
		elif FileAccess.file_exists(path):  # not imported yet (fresh drop, before the editor runs)
			s = AudioStreamOggVorbis.load_from_file(path) if ext == "ogg" else AudioStreamWAV.load_from_file(path)
		if s:
			# Loops must loop however the file was loaded: an imported .ogg defaults to playing once.
			if id.begins_with("ambience_") or id.ends_with("_loop"):
				if s is AudioStreamOggVorbis:
					(s as AudioStreamOggVorbis).loop = true
				elif s is AudioStreamWAV:
					(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			return s
	return null


# --- Synthesised placeholders ----------------------------------------------------------
# Each recipe fills a float buffer (-1..1). Cheap, recognisable, and replaceable by a file.

func synth(id: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var buf := PackedFloat32Array()
	var loop := false
	match id:
		"coin":
			buf = _tones([[1568.0, 0.0, 0.09], [2093.0, 0.05, 0.22]], 0.45)
		"step":
			buf = _noise(rng, 0.05, 0.25, 900.0)
		"swing":
			buf = _whoosh(rng, 0.14)
		"hit":
			buf = _mix(_sweep(160.0, 60.0, 0.12, 0.5, false), _noise(rng, 0.03, 0.3, 3000.0))
		"hurt":
			buf = _sweep(330.0, 140.0, 0.22, 0.35, true)
		"mob_die":
			buf = _mix(_sweep(220.0, 50.0, 0.35, 0.5, true), _noise(rng, 0.25, 0.25, 1200.0))
		"alert":
			buf = _mix(_tones([[440.0, 0.0, 0.5]], 0.42, true), _tones([[466.2, 0.0, 0.5]], 0.42, true))
		"death":
			buf = _mix(_sweep(196.0, 55.0, 1.2, 0.26, true), _sweep(185.0, 52.0, 1.2, 0.2, true))
		"quest_done":
			buf = _tones([[523.3, 0.0, 0.3], [659.3, 0.09, 0.3], [784.0, 0.18, 0.5]], 0.35)
		"quest_failed":
			buf = _tones([[392.0, 0.0, 0.3], [311.1, 0.15, 0.5]], 0.35, true)
		"dawn":
			buf = _tones([[880.0, 0.0, 1.2], [1318.5, 0.25, 1.2]], 0.18)
		"build":  # a mallet on a stake: low thunk plus a woody knock
			buf = _mix(_sweep(140.0, 70.0, 0.14, 0.55, false), _noise(rng, 0.06, 0.35, 1800.0))
		"dismantle":  # wood coming apart: two knocks and a scrape
			buf = _mix(_mix(_noise(rng, 0.05, 0.3, 1500.0), _tones([[180.0, 0.08, 0.1]], 0.3)), _whoosh(rng, 0.22))
		"ignite":  # a whump of flame, then crackle
			buf = _mix(_whoosh(rng, 0.3), _noise(rng, 0.45, 0.18, 4000.0))
		"chip":  # pick on stone: a bright clink over a gritty tick
			buf = _mix(_tones([[1760.0, 0.0, 0.07], [2637.0, 0.0, 0.05]], 0.28, true), _noise(rng, 0.04, 0.3, 5000.0))
		"rubble":  # a rock splitting: crack, then stones settling
			buf = _mix(_mix(_noise(rng, 0.06, 0.45, 3500.0), _sweep(120.0, 50.0, 0.25, 0.4, false)), _noise(rng, 0.35, 0.15, 900.0))
		"chop":  # an axe biting wood: a dull knock over a short splintery crack
			buf = _mix(_sweep(260.0, 150.0, 0.09, 0.5, false), _noise(rng, 0.05, 0.35, 2500.0))
		"creak":  # the last cut: wood groaning as the tree starts to go
			buf = _mix(_sweep(320.0, 170.0, 0.55, 0.2, true), _noise(rng, 0.08, 0.3, 2500.0))
		"thud":  # a tree hitting the ground: heavy thump, then leaves and twigs settling
			buf = _mix(_sweep(90.0, 38.0, 0.45, 0.6, false), _noise(rng, 0.55, 0.18, 3000.0))
		"pickup":  # something flying into your pack: a tiny soft blip
			buf = _tones([[1318.5, 0.0, 0.05], [1975.5, 0.035, 0.06]], 0.12)
		"thunder":  # a distant crack and a long low roll
			buf = _mix(_mix(_noise(rng, 0.25, 0.4, 2500.0), _sweep(70.0, 32.0, 2.2, 0.5, false)), _noise(rng, 2.4, 0.35, 180.0))
		"chest":  # a lid knock
			buf = _mix(_tones([[220.0, 0.0, 0.08]], 0.25), _noise(rng, 0.04, 0.2, 1200.0))
		"harbour_bell":  # a ship's bell: two strokes, a bright partial over a long hum
			buf = _mix(_tones([[987.8, 0.0, 1.1], [987.8, 0.45, 1.1]], 0.22), _tones([[2470.0, 0.0, 0.3], [2470.0, 0.45, 0.3]], 0.08))
		"rigging":  # a ship's timbers and rigging creaking
			buf = _mix(_sweep(210.0, 160.0, 0.5, 0.12, true), _noise(rng, 0.4, 0.08, 1400.0))
		"ambience_day":
			buf = _ambience(rng, false)
			loop = true
		"ambience_night":
			buf = _ambience(rng, true)
			loop = true
		_:
			buf = _tones([[660.0, 0.0, 0.1]], 0.3)
	return _to_wav(buf, loop)


func _len(seconds: float) -> int:
	return int(seconds * RATE)


## Sine pings with exponential decay: [[freq, start_s, length_s], ...]. `square` adds bite.
func _tones(notes: Array, amp: float, square: bool = false) -> PackedFloat32Array:
	var end := 0.0
	for n in notes:
		end = maxf(end, float(n[1]) + float(n[2]))
	var buf := PackedFloat32Array()
	buf.resize(_len(end) + 2)  # +2: per-note rounding can overshoot by a sample
	for n in notes:
		var f := float(n[0])
		var s0 := _len(float(n[1]))
		var count := mini(_len(float(n[2])), buf.size() - s0)
		for i in count:
			var t := float(i) / RATE
			var env := exp(-t * 6.0 / float(n[2])) * minf(1.0, t * 400.0)
			var v := sin(TAU * f * t)
			if square:
				v = clampf(v * 3.0, -1.0, 1.0) * 0.5 + sin(TAU * f * 2.0 * t) * 0.2
			buf[s0 + i] += v * env * amp
	return buf


## Pitch slide from f0 to f1 (a falling slide reads as pain or impact).
func _sweep(f0: float, f1: float, seconds: float, amp: float, square: bool) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(_len(seconds))
	var phase := 0.0
	for i in buf.size():
		var k := float(i) / buf.size()
		phase += TAU * lerpf(f0, f1, k) / RATE
		var v := sin(phase)
		if square:
			v = clampf(v * 2.5, -1.0, 1.0)
		buf[i] = v * amp * (1.0 - k) * minf(1.0, float(i) / 60.0)
	return buf


## Short filtered noise burst (footsteps, impacts). `cutoff` is a one-pole low-pass in Hz.
func _noise(rng: RandomNumberGenerator, seconds: float, amp: float, cutoff: float) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(_len(seconds))
	var a := 1.0 - exp(-TAU * cutoff / RATE)
	var y := 0.0
	for i in buf.size():
		y += a * (rng.randf_range(-1.0, 1.0) - y)
		var k := float(i) / buf.size()
		buf[i] = y * amp * pow(1.0 - k, 2.0) * 2.0
	return buf


## Noise whose brightness rises then falls: a blade through air.
func _whoosh(rng: RandomNumberGenerator, seconds: float) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(_len(seconds))
	var y := 0.0
	for i in buf.size():
		var k := float(i) / buf.size()
		var a := 1.0 - exp(-TAU * lerpf(400.0, 2500.0, sin(k * PI)) / RATE)
		y += a * (rng.randf_range(-1.0, 1.0) - y)
		buf[i] = y * sin(k * PI) * 0.5
	return buf


## An 8-second seamless loop: wind (slow brown noise with a swell) plus crickets at night or
## the odd bird by day. Every periodic element divides 8 s so the loop point is invisible.
func _ambience(rng: RandomNumberGenerator, night: bool) -> PackedFloat32Array:
	var seconds := 8.0
	var n := _len(seconds)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var brown := 0.0
	for i in n:
		var t := float(i) / RATE
		brown = clampf(brown * 0.995 + rng.randf_range(-1.0, 1.0) * 0.05, -1.0, 1.0)
		var swell := 0.6 + 0.4 * sin(TAU * t / 8.0) * sin(TAU * t / 4.0)
		buf[i] = brown * swell * (0.5 if night else 0.35)
	# Cross-fade the wind's tail into its head so the noise itself loops cleanly.
	var xf := _len(0.5)
	for i in xf:
		var k := float(i) / xf
		buf[i] = buf[i] * k + buf[n - xf + i] * (1.0 - k)
	if night:
		for c in 16:  # cricket chirps: bursts of a high pulsed tone
			var start := _len(c * 0.5 + rng.randf_range(0.0, 0.2))
			var f := 4200.0 + rng.randf_range(-200.0, 200.0)
			for i in _len(0.12):
				var t := float(i) / RATE
				var pulse := 1.0 if int(t * 60.0) % 2 == 0 else 0.0
				buf[(start + i) % n] += sin(TAU * f * t) * 0.05 * pulse
	else:
		for b in 3:  # birds: quick upward chirps
			var start := _len(1.0 + b * 2.6 + rng.randf_range(0.0, 0.6))
			for chirp in 2:
				var s0 := start + _len(chirp * 0.13)
				var f0 := 2600.0 + rng.randf_range(-300.0, 300.0)
				var ph := 0.0
				var cn := _len(0.08)
				for i in cn:
					var k := float(i) / cn
					ph += TAU * (f0 + 1400.0 * k) / RATE
					buf[(s0 + i) % n] += sin(ph) * 0.06 * sin(k * PI)
	return buf


func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate() if a.size() >= b.size() else b.duplicate()
	var other := b if a.size() >= b.size() else a
	for i in other.size():
		out[i] += other[i]
	return out


func _to_wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w
