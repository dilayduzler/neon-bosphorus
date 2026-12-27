extends Node
## Lightweight procedural cozy retro SFX synthesizer for Neon Bosphorus.
## Generates crisp 16-bit mono 22050 Hz AudioStreamWAV waveforms in memory
## with 0 external audio files (safe under --audio-driver Dummy and headless mode).

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 4
const DEFAULT_VOLUME_DB: float = -12.0

var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _sounds: Dictionary = {} # String -> AudioStreamWAV


func _ready() -> void:
	for i: int in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer%d" % i
		player.volume_db = DEFAULT_VOLUME_DB
		add_child(player)
		_players.append(player)

	_build_sounds()

	if is_instance_valid(EventBus):
		EventBus.money_changed.connect(_on_money_changed)
		EventBus.photo_captured.connect(_on_photo_captured)
		EventBus.hotbar_slot_changed.connect(_on_hotbar_slot_changed)
		EventBus.activity_completed.connect(_on_activity_completed)
		EventBus.buffs_changed.connect(_on_buffs_changed)


func play(sfx_name: String) -> void:
	if not _sounds.has(sfx_name) or _players.is_empty():
		return
	var stream: AudioStreamWAV = _sounds[sfx_name] as AudioStreamWAV
	if stream == null:
		return
	var chosen: AudioStreamPlayer = _acquire_player()
	chosen.stream = stream
	chosen.play()


func has_sound(sfx_name: String) -> bool:
	return _sounds.has(sfx_name)


func _acquire_player() -> AudioStreamPlayer:
	for p: AudioStreamPlayer in _players:
		if not p.playing:
			return p
	var chosen: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	return chosen


func _build_sounds() -> void:
	# "click": short soft blip
	_sounds["click"] = _make_tones([[740.0, 0.035, 0.35, "sine"]])
	# "cash": two-note ascending chime (E5 -> B5)
	_sounds["cash"] = _make_tones([
		[659.25, 0.07, 0.35, "triangle"],
		[987.77, 0.14, 0.40, "triangle"],
	])
	# "shutter": short noise click
	_sounds["shutter"] = _make_shutter()
	# "purr": warm low hum
	_sounds["purr"] = _make_purr()
	# "eat": soft double pop
	_sounds["eat"] = _make_tones([
		[320.0, 0.045, 0.35, "sine"],
		[0.0, 0.03, 0.0, "sine"],
		[440.0, 0.055, 0.35, "sine"],
	])
	# "cay": gentle rising chime
	_sounds["cay"] = _make_tones([
		[523.25, 0.08, 0.30, "sine"],
		[659.25, 0.08, 0.32, "sine"],
		[783.99, 0.14, 0.35, "sine"],
	])
	# "beat": soft kick/synth pulse
	_sounds["beat"] = _make_beat()
	# "fail": descending muted tone
	_sounds["fail"] = _make_tones([
		[330.0, 0.09, 0.32, "triangle"],
		[220.0, 0.15, 0.30, "triangle"],
	])
	# "levelup": 3-note arpeggio (C5 -> E5 -> G5 -> C6)
	_sounds["levelup"] = _make_tones([
		[523.25, 0.075, 0.35, "triangle"],
		[659.25, 0.075, 0.36, "triangle"],
		[783.99, 0.16, 0.40, "triangle"],
	])


func _make_tones(segments: Array) -> AudioStreamWAV:
	var total_samples: int = 0
	for seg_v: Variant in segments:
		var seg: Array = seg_v as Array
		total_samples += maxi(1, int(float(seg[1]) * float(SAMPLE_RATE)))

	var bytes := PackedByteArray()
	bytes.resize(total_samples * 2)
	var offset: int = 0
	for seg_v: Variant in segments:
		var seg: Array = seg_v as Array
		var freq: float = float(seg[0])
		var dur: float = float(seg[1])
		var amp: float = float(seg[2])
		var wave: String = String(seg[3])
		var count: int = maxi(1, int(dur * float(SAMPLE_RATE)))
		for i: int in range(count):
			var t: float = float(i) / float(SAMPLE_RATE)
			var progress: float = float(i) / float(count)
			var env: float = _envelope(progress)
			var sample_val: float = 0.0
			if freq > 0.0:
				var phase: float = fmod(t * freq, 1.0)
				if wave == "triangle":
					sample_val = (4.0 * absf(phase - 0.5) - 1.0) * amp * env
				else:
					sample_val = sin(TAU * freq * t) * amp * env
			var pcm: int = clampi(int(round(sample_val * 32767.0)), -32768, 32767)
			bytes.encode_s16((offset + i) * 2, pcm)
		offset += count

	return _pack_wav(bytes)


func _make_shutter() -> AudioStreamWAV:
	var count: int = int(0.055 * float(SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var env: float = pow(1.0 - progress, 2.5)
		var noise: float = rng.randf_range(-1.0, 1.0)
		var click: float = sin(TAU * 1200.0 * (float(i) / float(SAMPLE_RATE))) * 0.3
		var sample_val: float = (noise * 0.45 + click) * 0.45 * env
		var pcm: int = clampi(int(round(sample_val * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)
	return _pack_wav(bytes)


func _make_purr() -> AudioStreamWAV:
	var count: int = int(0.28 * float(SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var progress: float = float(i) / float(count)
		var env: float = _envelope(progress)
		var lfo: float = 0.65 + 0.35 * sin(TAU * 24.0 * t)
		var carrier: float = sin(TAU * 110.0 * t) * 0.7 + sin(TAU * 165.0 * t) * 0.3
		var sample_val: float = carrier * lfo * 0.35 * env
		var pcm: int = clampi(int(round(sample_val * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)
	return _pack_wav(bytes)


func _make_beat() -> AudioStreamWAV:
	var count: int = int(0.11 * float(SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(150.0, 52.0, pow(progress, 0.55))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - progress, 1.8)
		var sample_val: float = sin(phase) * 0.50 * env
		var pcm: int = clampi(int(round(sample_val * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)
	return _pack_wav(bytes)


func _envelope(progress: float) -> float:
	if progress < 0.08:
		return progress / 0.08
	if progress > 0.75:
		return maxf(0.0, (1.0 - progress) / 0.25)
	return 1.0


func _pack_wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _on_money_changed(_new_total: int, delta: int) -> void:
	if delta > 0:
		play("cash")


func _on_photo_captured(_photo_record: Dictionary) -> void:
	play("shutter")


func _on_hotbar_slot_changed(_slot_index: int) -> void:
	play("click")


func _on_activity_completed(_activity_id: StringName, payout: int) -> void:
	if payout > 0:
		play("cash")


func _on_buffs_changed() -> void:
	play("cay")
