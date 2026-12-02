class_name RetroSfx
extends Node

const SAMPLE_RATE := 22050
const BASE_LEAD_MIDI := 72 # C5
const BASE_BASS_MIDI := 48 # C3

# 64-step (4 bars x 16th notes) catchy 8-bit ECHO3 galley chiptune (MIDI note numbers, 0 = rest)
const MELODY_STEPS: Array[int] = [
	# Bar 1 (C major - playful bounce)
	72, 0, 76, 0, 79, 0, 76, 79, 84, 0, 79, 0, 76, 0, 74, 0,
	# Bar 2 (G7 -> C turnaround)
	74, 0, 77, 0, 79, 0, 77, 74, 72, 0, 76, 0, 79, 0, 0, 0,
	# Bar 3 (F major -> G major upbeat lift)
	81, 0, 81, 79, 77, 0, 76, 0, 74, 0, 76, 77, 79, 0, 83, 0,
	# Bar 4 (E7/Am -> G7 playful galley cadence)
	84, 0, 83, 0, 81, 0, 79, 76, 74, 0, 77, 0, 76, 74, 72, 0,
]

const BASS_STEPS: Array[int] = [
	# Bar 1: C - G - C - G
	48, 0, 60, 0, 55, 0, 60, 0, 48, 0, 60, 0, 55, 0, 52, 0,
	# Bar 2: G - D - G - C
	43, 0, 55, 0, 50, 0, 55, 0, 48, 0, 55, 0, 52, 0, 48, 0,
	# Bar 3: F - C - G - D
	41, 0, 53, 0, 48, 0, 53, 0, 43, 0, 55, 0, 50, 0, 55, 0,
	# Bar 4: A - E - G - G
	45, 0, 57, 0, 52, 0, 55, 0, 43, 0, 50, 0, 55, 0, 43, 0,
]

# 1 = kick, 2 = snare, 3 = hihat
const DRUM_STEPS: Array[int] = [
	1, 0, 3, 0, 2, 0, 3, 0, 1, 0, 3, 1, 2, 0, 3, 0,
]

var _streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0

# Music synth voices
var _lead_players: Array[AudioStreamPlayer] = []
var _lead_idx: int = 0
var _bass_player: AudioStreamPlayer
var _drum_player: AudioStreamPlayer
var _fire_player: AudioStreamPlayer

var _lead_wav: AudioStreamWAV
var _bass_wav: AudioStreamWAV
var _kick_wav: AudioStreamWAV
var _snare_wav: AudioStreamWAV
var _hihat_wav: AudioStreamWAV
var _fire_loop_wav: AudioStreamWAV

var muted: bool = false
var music_muted: bool = false
var music_playing: bool = false
var current_bpm: float = 118.0

var _step_idx: int = 0
var _step_accum: float = 0.0
var _burning_count: int = 0


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -7.0
		add_child(p)
		_sfx_players.append(p)

	for i in 2:
		var lp := AudioStreamPlayer.new()
		lp.volume_db = -14.0
		add_child(lp)
		_lead_players.append(lp)

	_bass_player = AudioStreamPlayer.new()
	_bass_player.volume_db = -12.0
	add_child(_bass_player)

	_drum_player = AudioStreamPlayer.new()
	_drum_player.volume_db = -15.0
	add_child(_drum_player)

	_fire_player = AudioStreamPlayer.new()
	_fire_player.volume_db = -10.0
	add_child(_fire_player)

	_build_all_sounds()


func play(sfx_name: String) -> void:
	if muted or not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _sfx_players[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx_players.size()
	p.stream = _streams[sfx_name]
	p.play()


func start_music(start_bpm: float = 118.0) -> void:
	current_bpm = start_bpm
	_step_idx = 0
	_step_accum = 0.0
	music_playing = true


func stop_music() -> void:
	music_playing = false
	for lp in _lead_players:
		lp.stop()
	_bass_player.stop()
	_drum_player.stop()


func pause_music() -> void:
	music_playing = false
	for lp in _lead_players:
		lp.stop()
	_bass_player.stop()
	_drum_player.stop()


func resume_music() -> void:
	music_playing = true


func set_music_bpm(bpm: float) -> void:
	current_bpm = clampf(bpm, 95.0, 185.0)


func set_burning_count(count: int) -> void:
	_burning_count = maxi(0, count)
	if muted or _burning_count == 0:
		if _fire_player.playing:
			_fire_player.stop()
		return
	_fire_player.volume_db = lerpf(-11.0, -5.0, clampf(float(_burning_count - 1) / 2.0, 0.0, 1.0))
	if not _fire_player.playing:
		_fire_player.stream = _fire_loop_wav
		_fire_player.play()


func set_all_muted(is_muted: bool) -> void:
	muted = is_muted
	if muted:
		if _fire_player.playing:
			_fire_player.stop()
		for lp in _lead_players:
			lp.stop()
		_bass_player.stop()
		_drum_player.stop()
	elif _burning_count > 0:
		set_burning_count(_burning_count)


func _process(delta: float) -> void:
	if not music_playing or muted or music_muted:
		return

	# 16th-note step duration: 60 / bpm / 4
	var step_dur := 15.0 / current_bpm
	_step_accum += delta
	if _step_accum >= step_dur:
		_step_accum -= step_dur
		# Guard against lag spikes stacking multiple steps
		if _step_accum > step_dur:
			_step_accum = 0.0
		_trigger_music_step(_step_idx)
		_step_idx = (_step_idx + 1) % MELODY_STEPS.size()


func _trigger_music_step(step: int) -> void:
	var lead_note: int = MELODY_STEPS[step]
	if lead_note > 0:
		var lp: AudioStreamPlayer = _lead_players[_lead_idx]
		_lead_idx = (_lead_idx + 1) % _lead_players.size()
		lp.stream = _lead_wav
		lp.pitch_scale = pow(2.0, float(lead_note - BASE_LEAD_MIDI) / 12.0)
		lp.play()

	var bass_note: int = BASS_STEPS[step]
	if bass_note > 0:
		_bass_player.stream = _bass_wav
		_bass_player.pitch_scale = pow(2.0, float(bass_note - BASE_BASS_MIDI) / 12.0)
		_bass_player.play()

	var drum: int = DRUM_STEPS[step % DRUM_STEPS.size()]
	if drum == 1:
		_drum_player.stream = _kick_wav
		_drum_player.pitch_scale = 1.0
		_drum_player.play()
	elif drum == 2:
		_drum_player.stream = _snare_wav
		_drum_player.pitch_scale = 1.0
		_drum_player.play()
	elif drum == 3:
		_drum_player.stream = _hihat_wav
		_drum_player.pitch_scale = 1.0
		_drum_player.play()


func _build_all_sounds() -> void:
	# Gameplay SFX
	_streams["plop"] = _make_sweep(340.0, 620.0, 0.08, "sine", 0.55)
	_streams["wrong"] = _make_sweep(210.0, 115.0, 0.16, "saw", 0.45)
	_streams["ready"] = _make_notes([523.25, 659.25, 783.99], 0.07, "square", 0.35)
	_streams["serve"] = _make_notes([523.25, 659.25, 783.99, 1046.5], 0.065, "square", 0.4)
	_streams["alarm"] = _make_notes([880.0, 660.0], 0.075, "square", 0.28)
	_streams["burn"] = _make_sweep(280.0, 75.0, 0.32, "noise_saw", 0.55)
	_streams["trash"] = _make_sweep(300.0, 140.0, 0.12, "triangle", 0.45)
	_streams["extinguish"] = _make_sweep(740.0, 290.0, 0.16, "sizzle_down", 0.48)
	_streams["levelup"] = _make_notes([440.0, 554.37, 659.25, 880.0], 0.08, "square", 0.42)
	_streams["tick"] = _make_sweep(980.0, 820.0, 0.045, "square", 0.24)
	_streams["bonus_start"] = _make_notes([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.065, "pulse25", 0.45)
	_streams["bonus_win"] = _make_notes([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1318.5], 0.065, "pulse25", 0.48)
	_streams["bonus_fail"] = _make_notes([440.0, 392.0, 329.63, 261.63], 0.08, "triangle", 0.45)

	# 8-bit chiptune instrument samples
	var c5_freq := 523.25
	var c3_freq := 130.81
	_lead_wav = _make_instrument(c5_freq, 0.13, "pulse25", 0.45)
	_bass_wav = _make_instrument(c3_freq, 0.14, "triangle", 0.65)
	_kick_wav = _make_sweep(165.0, 46.0, 0.085, "sine", 0.72)
	_snare_wav = _make_noise_hit(0.075, 0.48, 0.4)
	_hihat_wav = _make_noise_hit(0.032, 0.28, 0.85)

	# Seamless crackling fire + sizzle loop for burning pots!
	_fire_loop_wav = _make_fire_crackle_loop(1.6)


func _make_instrument(freq: float, duration: float, wave: String, gain: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(max(count - 1, 1))
		phase += TAU * freq / float(SAMPLE_RATE)
		var attack := minf(1.0, t * 40.0)
		var release := pow(1.0 - t, 1.35)
		var sample := _osc(phase, wave) * attack * release * gain
		_write_s16(data, i, sample)
	return _wrap_wav(data, SAMPLE_RATE)


func _make_noise_hit(duration: float, gain: float, hp_mix: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var prev := 0.0
	for i in count:
		var t := float(i) / float(max(count - 1, 1))
		var n := randf_range(-1.0, 1.0)
		var hp := n - prev * 0.85
		prev = n
		var env := pow(1.0 - t, 2.2)
		var sample := lerpf(n, hp, hp_mix) * env * gain
		_write_s16(data, i, sample)
	return _wrap_wav(data, SAMPLE_RATE)


func _make_fire_crackle_loop(duration: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var lp_rumble := 0.0
	var prev_n := 0.0
	var crackle_env := 0.0
	var crackle_sign := 1.0
	var phase_rumble := 0.0
	for i in count:
		var t := float(i) / float(count)
		# Low flame roar / burner whoosh
		var n1 := randf_range(-1.0, 1.0)
		lp_rumble = lp_rumble * 0.94 + n1 * 0.06
		phase_rumble += TAU * (52.0 + sin(t * TAU * 3.0) * 10.0) / float(SAMPLE_RATE)
		var roar := lp_rumble * 2.2 + sin(phase_rumble) * 0.14

		# Continuous boiling/burning sizzle
		var n2 := randf_range(-1.0, 1.0)
		var sizzle := (n2 - prev_n * 0.7) * 0.22
		prev_n = n2

		# Random sharp fire crackle pops
		if crackle_env <= 0.01 and randf() < 0.0022:
			crackle_env = randf_range(0.55, 1.0)
			crackle_sign = 1.0 if randf() > 0.5 else -1.0
		var pop := 0.0
		if crackle_env > 0.01:
			pop = (randf_range(-0.5, 0.5) + crackle_sign * 0.75) * crackle_env * 0.55
			crackle_env *= 0.91

		# Gentle crossfade at loop boundaries to prevent click
		var edge := 1.0
		if i < 220:
			edge = float(i) / 220.0
		elif i > count - 220:
			edge = float(count - i) / 220.0

		var sample := clampf((roar + sizzle + pop) * 0.65 * edge, -0.95, 0.95)
		_write_s16(data, i, sample)

	var wav := _wrap_wav(data, SAMPLE_RATE)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav


func _make_sweep(f0: float, f1: float, duration: float, wave: String, gain: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(max(count - 1, 1))
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * minf(1.0, t * 25.0)
		var sample := _osc(phase, wave) * env * gain
		_write_s16(data, i, sample)
	return _wrap_wav(data, SAMPLE_RATE)


func _make_notes(freqs: Array, note_dur: float, wave: String, gain: float) -> AudioStreamWAV:
	var per_note := int(SAMPLE_RATE * note_dur)
	var total := per_note * freqs.size()
	var data := PackedByteArray()
	data.resize(total * 2)
	var idx := 0
	for f_var in freqs:
		var freq := float(f_var)
		var phase := 0.0
		for i in per_note:
			var t := float(i) / float(max(per_note - 1, 1))
			phase += TAU * freq / float(SAMPLE_RATE)
			var env := (1.0 - t * 0.7) * minf(1.0, t * 30.0)
			var sample := _osc(phase, wave) * env * gain
			_write_s16(data, idx, sample)
			idx += 1
	return _wrap_wav(data, SAMPLE_RATE)


func _osc(phase: float, wave: String) -> float:
	match wave:
		"square":
			return 1.0 if sin(phase) >= 0.0 else -1.0
		"pulse25":
			var p := fposmod(phase / TAU, 1.0)
			return 1.0 if p < 0.25 else -1.0
		"saw":
			return 2.0 * fposmod(phase / TAU, 1.0) - 1.0
		"triangle":
			return 2.0 * absf(2.0 * fposmod(phase / TAU, 1.0) - 1.0) - 1.0
		"noise_saw":
			var saw := 2.0 * fposmod(phase / TAU, 1.0) - 1.0
			return saw * 0.65 + randf_range(-0.35, 0.35)
		"sizzle_down":
			return sin(phase) * 0.35 + randf_range(-0.65, 0.65)
		_:
			return sin(phase)


func _write_s16(data: PackedByteArray, sample_index: int, sample: float) -> void:
	var val := clampi(int(sample * 32767.0), -32768, 32767)
	data[sample_index * 2] = val & 0xFF
	data[sample_index * 2 + 1] = (val >> 8) & 0xFF


func _wrap_wav(data: PackedByteArray, rate: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
