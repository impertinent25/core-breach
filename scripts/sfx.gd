class_name Sfx
extends RefCounted

static func tone(freq: float, ms: int, volume: float = 0.28, wave: String = "square") -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * ms / 1000.0)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / float(rate)
		var env := 1.0 - float(i) / float(n)
		var s := 0.0
		var phase := fmod(t * freq, 1.0)
		if wave == "square":
			s = 1.0 if phase < 0.5 else -1.0
		elif wave == "noise":
			s = randf() * 2.0 - 1.0
		else:
			s = sin(t * freq * TAU)
		var sample := int(clampf(s * env * volume, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream

static func hit() -> AudioStreamWAV:
	return tone(180.0, 70, 0.34, "square")

static func swing() -> AudioStreamWAV:
	return tone(420.0, 50, 0.16, "square")

static func hurt() -> AudioStreamWAV:
	return tone(110.0, 90, 0.3, "noise")

static func jump() -> AudioStreamWAV:
	return tone(260.0, 80, 0.18, "square")

static func go() -> AudioStreamWAV:
	return tone(660.0, 120, 0.22, "square")

static func clear() -> AudioStreamWAV:
	return tone(520.0, 180, 0.2, "sine")
