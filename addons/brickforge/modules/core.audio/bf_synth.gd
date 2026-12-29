@tool
class_name BFSynth
extends RefCounted
## Generates small original sound effects and tunes.

const RATE: int = 22050

enum Wave { SINE, SQUARE, TRIANGLE, NOISE }


static func make_default_sounds() -> Dictionary[StringName, AudioStream]:
	return {
		&"stud": tone([1320.0, 1760.0], 0.09, Wave.TRIANGLE, 0.35),
		&"break": tone([220.0, 90.0], 0.22, Wave.NOISE, 0.6),
		&"build": tone([520.0], 0.05, Wave.SQUARE, 0.25),
		&"build_done": tone([523.0, 659.0, 784.0, 1046.0], 0.4, Wave.TRIANGLE, 0.45),
		&"jump": tone([300.0, 520.0], 0.12, Wave.TRIANGLE, 0.3),
		&"swing": tone([700.0, 300.0], 0.1, Wave.NOISE, 0.25),
		&"hit": tone([180.0, 80.0], 0.12, Wave.SQUARE, 0.4),
		&"hurt": tone([420.0, 210.0], 0.2, Wave.SQUARE, 0.35),
		&"death": tone([400.0, 300.0, 200.0, 100.0], 0.5, Wave.SQUARE, 0.4),
		&"heart": tone([660.0, 880.0], 0.2, Wave.SINE, 0.45),
		&"shoot": tone([1400.0, 300.0], 0.14, Wave.SQUARE, 0.25),
		&"magic": tone([500.0, 900.0, 1400.0], 0.3, Wave.SINE, 0.35),
		&"explosion": tone([160.0, 40.0], 0.6, Wave.NOISE, 0.9),
		&"collect": tone([784.0, 988.0, 1175.0, 1568.0], 0.6, Wave.TRIANGLE, 0.5),
		&"switch": tone([300.0, 450.0], 0.1, Wave.SQUARE, 0.35),
		&"door": tone([90.0, 130.0], 0.5, Wave.NOISE, 0.4),
		&"denied": tone([200.0, 150.0], 0.22, Wave.SQUARE, 0.3),
		&"swap": tone([600.0, 800.0], 0.1, Wave.TRIANGLE, 0.35),
		&"step": tone([140.0], 0.03, Wave.NOISE, 0.12),
		&"menu_move": tone([600.0], 0.04, Wave.TRIANGLE, 0.3),
		&"menu_accept": tone([600.0, 900.0], 0.1, Wave.TRIANGLE, 0.35),
		&"voice": tone([260.0, 330.0, 240.0], 0.22, Wave.TRIANGLE, 0.3),
		&"voice_low": tone([150.0, 190.0, 130.0], 0.26, Wave.TRIANGLE, 0.35),
		&"voice_high": tone([520.0, 700.0, 560.0], 0.18, Wave.TRIANGLE, 0.28),
		&"voice_robot": tone([300.0, 450.0, 300.0, 600.0], 0.24, Wave.SQUARE, 0.16),
		&"voice_monster": tone([90.0, 60.0, 110.0], 0.4, Wave.NOISE, 0.5),
		&"step_metal": tone([700.0, 500.0], 0.04, Wave.SQUARE, 0.06),
		&"step_heavy": tone([70.0], 0.09, Wave.NOISE, 0.3),
		&"freeze": tone([1800.0, 1200.0, 600.0], 0.4, Wave.SINE, 0.4),
		&"beam": tone([900.0, 1100.0, 900.0], 0.25, Wave.SQUARE, 0.2),
		&"scan": tone([400.0, 1600.0], 0.35, Wave.SINE, 0.25),
		&"slam": tone([120.0, 50.0], 0.35, Wave.NOISE, 0.8),
		&"splash": tone([500.0, 900.0, 300.0], 0.3, Wave.NOISE, 0.4),
		&"engine": tone([80.0, 95.0, 80.0], 0.3, Wave.SQUARE, 0.15),
		&"fanfare": tone([523.0, 523.0, 784.0, 659.0, 784.0, 1046.0], 1.3, Wave.TRIANGLE, 0.5),
	}


## Slides through the given frequencies and fades out.
static func tone(frequencies: Array, seconds: float, wave: Wave, volume: float) -> AudioStreamWAV:
	var samples: int = int(seconds * RATE)
	var buffer: PackedByteArray = PackedByteArray()
	buffer.resize(samples * 2)
	var phase: float = 0.0
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	var held_noise: float = 0.0
	for index: int in samples:
		var progress: float = float(index) / samples
		var step: float = progress * frequencies.size()
		var from: int = mini(int(step), frequencies.size() - 1)
		var frequency: float = lerpf(frequencies[from], frequencies[mini(from + 1, frequencies.size() - 1)], smoothstep(0.7, 1.0, step - from))
		phase += frequency / RATE
		if phase >= 1.0:
			phase -= floorf(phase)
			held_noise = random.randf_range(-1.0, 1.0)
		var value: float = sample(wave, phase) if wave != Wave.NOISE else (held_noise + random.randf_range(-1.0, 1.0)) * 0.5
		var envelope: float = minf(progress * 40.0, 1.0) * (1.0 - progress)
		buffer.encode_s16(index * 2, int(clampf(value * envelope * volume, -1.0, 1.0) * 32000.0))
	return stream(buffer)


static func sample(wave: Wave, phase: float) -> float:
	match wave:
		Wave.SQUARE:
			return 0.6 if phase < 0.5 else -0.6
		Wave.TRIANGLE:
			return 4.0 * absf(phase - 0.5) - 1.0
	return sin(phase * TAU)


static func stream(buffer: PackedByteArray) -> AudioStreamWAV:
	var result: AudioStreamWAV = AudioStreamWAV.new()
	result.format = AudioStreamWAV.FORMAT_16_BITS
	result.mix_rate = RATE
	result.data = buffer
	return result
