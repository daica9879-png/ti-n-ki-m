extends Node
## Autoload: AudioSynth (Fused from ti-n-ki-m)
## Zero-CPU-lag procedural Cổ Phong Pentatonic & Combat SFX engine using pre-baked AudioStreamWAV!

const SAMPLE_RATE := 16000

var muted: bool = false
var _pool: Array = []
var _pool_idx: int = 0
var _sfx: Dictionary = {}

func _ready() -> void:
	# A headless run and the dummy mixer have no output device. The driver
	# accessor is unavailable on 4.3, which still tears down its pool below.
	if DisplayServer.get_name() == "headless":
		return
	if AudioServer.has_method("get_driver_name") and AudioServer.call("get_driver_name") == "Dummy":
		return
	for _i in range(8):
		var ap := AudioStreamPlayer.new()
		ap.volume_db = -10.0
		add_child(ap)
		_pool.append(ap)

	_sfx["slash"] = _bake_tone("noise", 1200.0, 260.0, 0.09, 0.38)
	_sfx["hit"] = _bake_tone("saw", 190.0, 52.0, 0.08, 0.34)
	_sfx["crit"] = _bake_tone("square", 360.0, 62.0, 0.13, 0.42)
	_sfx["chime"] = _bake_tone("sine", 880.0, 1320.0, 0.16, 0.32)
	_sfx["dash"] = _bake_tone("sine", 220.0, 760.0, 0.11, 0.34)
	_sfx["skill"] = _bake_tone("triangle", 523.25, 783.99, 0.22, 0.38)
	_sfx["ultimate"] = _bake_tone("saw", 146.83, 440.0, 0.36, 0.42)
	_sfx["thunder"] = _bake_tone("noise", 900.0, 90.0, 0.34, 0.48)
	_sfx["level_up"] = _bake_tone("triangle", 392.0, 784.0, 0.40, 0.42)
	_sfx["portal"] = _bake_tone("sine", 320.0, 1080.0, 0.28, 0.36)
	_sfx["forge"] = _bake_tone("square", 880.0, 845.0, 0.24, 0.36)

	# Wire global gameplay events automatically so combat & world feel alive immediately!
	Events.hit_confirmed.connect(func(_d, is_crit, _s, _p, _l): play_sfx("crit" if is_crit else "hit"))
	Events.enemy_posture_broken.connect(func(_e, _p): play_sfx("thunder"))
	Events.realm_breakthrough.connect(func(_r, _s, _l): play_sfx("level_up"))
	Events.zone_changed.connect(func(_id, _d): play_sfx("portal"))
	Events.calligraphy_ultimate_triggered.connect(func(_t, _s, _c): play_sfx("ultimate"))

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
		match wave:
			"sine": raw = sin(ph * TAU)
			"triangle": raw = 4.0 * absf(ph - 0.5) - 1.0
			"saw": raw = 2.0 * ph - 1.0
			"square": raw = 1.0 if ph < 0.5 else -1.0
			_:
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

func play_sfx(key: String, pitch: float = 1.0, vol_db: float = -10.0) -> void:
	if muted or _pool.is_empty() or not _sfx.has(key):
		return
	var ap: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	ap.stream = _sfx[key]
	ap.pitch_scale = clampf(pitch + randf_range(-0.05, 0.05), 0.25, 3.0)
	ap.volume_db = vol_db
	ap.play()

func _exit_tree() -> void:
	for player: AudioStreamPlayer in _pool:
		player.stop()
		player.stream = null
	_pool.clear()
	_sfx.clear()
