extends AudioStreamPlayer

const Run := preload("res://scripts/ChamberRun.gd")
const RATE := 22050
var sounds := {}


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	volume_db = -9
	_make("whisper", 1.55, 121, 71, 0.89)
	_make("possess", 0.63, 85, 305, 0.12)
	_make("miss", 0.28, 180, 59, 0.95)
	_make("hit", 0.29, 194, 44, 0.52)
	_make("hurt", 0.35, 91, 39, 0.27)
	_make("draw_soul", Run.HOLD_SECONDS, 114, 494, 0.25)
	_make("release", 0.21, 256, 116, 0.42)
	_make("harvest", 1.1, 494, 92, 0.18)
	_make("pin", 0.14, 1100, 390, 0.3)
	_make("gate", 1.5, 96, 38, 0.6)
	_make("leave", 1.7, 196, 392, 0.06)
	_make("death", 0.87, 136, 35, 0.38)


func _make(cue: String, duration: float, start: float, finish: float, breath: float) -> void:
	var samples := PackedByteArray()
	var count := int(duration * RATE)
	samples.resize(count * 2)
	var phase := 0.0
	var air := 0.0
	for i in count:
		var t := float(i) / count
		var envelope := minf(1, t * 80) * pow(1 - t, 2)
		if cue in ["whisper", "miss", "draw_soul"]:
			envelope = pow(sin(PI * t), 2)
		phase += TAU * lerpf(start, finish, t) / RATE
		air = lerpf(air, randf_range(-1, 1), 0.19)
		var tone := sin(phase) * 0.6 + sin(phase * 2.01) * 0.23 + sin(phase * 1.5) * 0.16
		var value := lerpf(tone, air * 1.6, breath) * envelope
		samples.encode_s16(i * 2, int(clampf(value, -1, 1) * 32767))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = samples
	sounds[cue] = sound


func play_cue(cue: String) -> void:
	if not sounds.has(cue):
		return
	stream = sounds[cue]
	play()
