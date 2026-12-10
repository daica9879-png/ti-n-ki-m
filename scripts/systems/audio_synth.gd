extends Node
## Autoload: AudioSynth
## Zero-CPU-lag procedural Cổ Phong Pentatonic & Combat SFX engine using pre-baked AudioStreamWAV + native C++ AudioStreamPlayer pool!

const SAMPLE_RATE := 16000
const SCALE_TRANQUIL := [261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33]
const SCALE_DARK := [220.0, 261.63, 293.66, 329.63, 440.0, 523.25, 587.33]
const SCALE_WAR := [146.83, 174.61, 196.0, 220.0, 261.63, 293.66, 329.63]

const PATTERNS := {
	"tranquil": [0, 2, 4, 5, 4, 3, 2, 1, 0, 4, 6, 4],
	"mystic": [0, 3, 4, 2, 5, 3, 1, 0],
	"war": [0, 0, 3, 2, 4, 3, 1, 0],
	"boss": [0, 2, 3, 5, 4, 2, 1, 0],
}

var muted: bool = false
var _pool: Array = []
var _pool_idx: int = 0
var _sfx: Dictionary = {}
var _ambient_timer: float = 0.0
var _ambient_step: int = 0

func _ready() -> void:
	for _i in range(8):
		var ap := AudioStreamPlayer.new()
		ap.volume_db = -8.0
		add_child(ap)
		_pool.append(ap)

	# Pre-bake ultra-lightweight 16kHz 8-bit/16-bit PCM WAV clips once (~15 ms total, 0.00 ms per-frame CPU!)
	_sfx["note_sine"] = _bake_tone("sine", 440.0, 438.0, 0.48, 0.35)
	_sfx["note_tri"] = _bake_tone("triangle", 440.0, 437.0, 0.42, 0.32)
	_sfx["note_saw"] = _bake_tone("saw", 220.0, 218.0, 0.32, 0.22)
	_sfx["drum"] = _bake_tone("sine", 115.0, 38.0, 0.16, 0.48)
	_sfx["slash"] = _bake_tone("noise", 1200.0, 260.0, 0.09, 0.42)
	_sfx["hit"] = _bake_tone("saw", 190.0, 52.0, 0.08, 0.38)
	_sfx["crit"] = _bake_tone("square", 360.0, 62.0, 0.13, 0.45)
	_sfx["chime"] = _bake_tone("sine", 880.0, 1320.0, 0.14, 0.35)
	_sfx["dash"] = _bake_tone("sine", 220.0, 760.0, 0.11, 0.38)
	_sfx["skill_q"] = _bake_tone("triangle", 523.25, 783.99, 0.22, 0.42)
	_sfx["skill_e"] = _bake_tone("triangle", 329.63, 220.0, 0.24, 0.42)
	_sfx["skill_r"] = _bake_tone("saw", 146.83, 440.0, 0.32, 0.42)
	_sfx["thunder"] = _bake_tone("noise", 900.0, 90.0, 0.36, 0.55)
	_sfx["hurt"] = _bake_tone("saw", 150.0, 48.0, 0.18, 0.48)
	_sfx["forge"] = _bake_tone("square", 880.0, 845.0, 0.26, 0.38)
	_sfx["level_up"] = _bake_tone("triangle", 392.0, 784.0, 0.38, 0.44)
	_sfx["boss_roar"] = _bake_tone("saw", 105.0, 38.0, 0.45, 0.48)
	_sfx["swap"] = _bake_tone("triangle", 480.0, 920.0, 0.07, 0.32)

func _bake_tone(wave: String, f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var count := maxi(64, int(dur * float(SAMPLE_RATE)))
	var data := PackedByteArray()
	data.resize(count * 2)
	var inv_rate := 1.0 / float(SAMPLE_RATE)
	var ph := 0.0
	var seed_v: int = 1234567
	for i in range(count):
		var p := float(i) / float(count)
		var env := (1.0 - p) * (1.0 - p) * minf(1.0, float(i) / 90.0)
		var freq := lerpf(f0, f1, p)
		ph += freq * inv_rate
		ph -= floorf(ph)
		var raw := 0.0
		if wave == "sine":
			raw = sin(ph * TAU)
		elif wave == "triangle":
			raw = 4.0 * absf(ph - 0.5) - 1.0
		elif wave == "saw":
			raw = 2.0 * ph - 1.0
		elif wave == "square":
			raw = 1.0 if ph < 0.5 else -1.0
		else:
			seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
			raw = (float(seed_v % 2000) / 1000.0) - 1.0
		var s16 := clampi(int(raw * env * amp * 32000.0), -32767, 32767)
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav

func _play_clip(key: String, pitch: float = 1.0, vol_db: float = -8.0) -> void:
	if muted or _pool.is_empty() or not _sfx.has(key):
		return
	var ap: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	ap.stream = _sfx[key]
	ap.pitch_scale = clampf(pitch, 0.25, 3.0)
	ap.volume_db = vol_db
	ap.play()

func set_muted(m: bool) -> void:
	muted = m
	if m:
		for ap in _pool:
			(ap as AudioStreamPlayer).stop()

func is_muted() -> bool:
	return muted

func update_ambient(dt: float, in_boss: bool, mood: String = "mystic") -> void:
	if muted:
		return
	_ambient_timer -= dt
	if _ambient_timer > 0.0:
		return
	var eff_mood := "boss" if in_boss else mood
	var interval: float = 0.42 if eff_mood == "boss" else (0.58 if eff_mood == "war" else (0.95 if eff_mood == "tranquil" else 0.8))
	_ambient_timer = interval
	var scale: Array = SCALE_TRANQUIL if eff_mood == "tranquil" else (SCALE_WAR if (eff_mood == "war" or eff_mood == "boss") else SCALE_DARK)
	var pat: Array = PATTERNS.get(eff_mood, PATTERNS["mystic"])
	var idx: int = pat[_ambient_step % pat.size()]
	var step := _ambient_step
	_ambient_step += 1
	var freq: float = float(scale[idx]) * (1.0 if eff_mood == "tranquil" else 0.5)
	if eff_mood == "tranquil":
		_play_clip("note_sine", freq / 440.0, -14.0)
	elif eff_mood == "boss":
		_play_clip("note_saw", freq / 220.0, -14.0)
	else:
		_play_clip("note_tri", freq / 440.0, -14.0)
	if (eff_mood == "boss" or eff_mood == "war") and step % 2 == 0:
		_play_clip("drum", 1.0, -11.0)

func play_thunder_strike() -> void:
	_play_clip("thunder", 1.0, -5.0)
	_play_clip("boss_roar", 1.15, -10.0)

func play_slash(combo_step: int) -> void:
	_play_clip("slash", 0.9 + float(combo_step) * 0.16, -9.0)

func play_hit(is_crit: bool, is_counter: bool) -> void:
	_play_clip("crit" if is_crit else "hit", 1.0 + randf() * 0.12, -8.0 if is_crit else -11.0)
	if is_counter or is_crit:
		_play_clip("chime", 1.25 if is_counter else 1.0, -11.0)

func play_dash() -> void:
	_play_clip("dash", 1.0, -10.0)

func play_skill(kind: String) -> void:
	var k := "skill_q" if kind == "q" else ("skill_e" if kind == "e" else "skill_r")
	_play_clip(k, 1.0, -7.0)

func play_pickup(is_rare: bool) -> void:
	var f: float = float(SCALE_TRANQUIL[randi() % 5 + (2 if is_rare else 0)])
	_play_clip("chime", f / 660.0, -9.0 if is_rare else -13.0)

func play_player_hurt() -> void:
	_play_clip("hurt", 1.0, -7.0)

func play_forge_clang() -> void:
	_play_clip("forge", 1.0, -7.0)

func play_level_up() -> void:
	_play_clip("level_up", 1.0, -6.0)

func play_boss_roar() -> void:
	_play_clip("boss_roar", 1.0, -6.0)

func play_weapon_swap() -> void:
	_play_clip("swap", 1.0, -11.0)
