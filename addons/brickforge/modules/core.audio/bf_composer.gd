@tool
class_name BFComposer
extends RefCounted
## Writes short original tunes in code. Every tune has a calm layer and an action layer of the same length.

const RATE: int = 22050
## Name -> [beats per minute, scale steps, chord roots per bar, melody seed, is minor feel, melody wave]
const TUNES: Dictionary[StringName, Array] = {
	&"title": [104.0, [0, 2, 4, 5, 7, 9, 11], [0, 5, 3, 4, 0, 5, 4, 0], 11, BFSynth.Wave.TRIANGLE],
	&"hub": [96.0, [0, 2, 4, 5, 7, 9, 11], [0, 3, 0, 4, 5, 3, 4, 0], 23, BFSynth.Wave.TRIANGLE],
	&"adventure": [118.0, [0, 2, 4, 5, 7, 9, 10], [0, 6, 3, 0, 0, 6, 4, 0], 5, BFSynth.Wave.SQUARE],
	&"sky": [126.0, [0, 2, 4, 6, 7, 9, 11], [0, 1, 4, 0, 5, 1, 4, 0], 31, BFSynth.Wave.TRIANGLE],
	&"castle": [100.0, [0, 2, 3, 5, 7, 8, 11], [0, 5, 3, 4, 0, 3, 4, 0], 17, BFSynth.Wave.SQUARE],
	&"boss": [140.0, [0, 1, 4, 5, 7, 8, 10], [0, 0, 1, 0, 5, 5, 1, 0], 41, BFSynth.Wave.SQUARE],
}

## Name -> [seconds per step, wave, semitones over G4 per step; -99 is a pause, the last step is held].
const STINGERS: Dictionary[StringName, Array] = {
	&"win": [0.13, BFSynth.Wave.SQUARE, [0, 4, 7, 12, -99, 7, 12]],
	&"boss_win": [0.15, BFSynth.Wave.SQUARE, [0, 0, 0, 5, 9, 7, 9, 12]],
	&"boss_phase": [0.11, BFSynth.Wave.SQUARE, [-12, -11, -12, -6]],
	&"quest": [0.12, BFSynth.Wave.TRIANGLE, [7, 9, 12, 16]],
	&"defeat": [0.2, BFSynth.Wave.TRIANGLE, [0, -1, -2, -3]],
}


## A short phrase that is played once, over the music.
static func compose_stinger(id: StringName) -> AudioStreamWAV:
	var phrase: Array = STINGERS[id]
	var step: float = phrase[0]
	var notes: Array = phrase[2]
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(int((notes.size() * step + 0.9) * RATE))
	for index: int in notes.size():
		var semitone: int = notes[index]
		if semitone <= -99:
			continue
		var is_last: bool = index == notes.size() - 1
		for part: Array in [[0, 0.16], [-12, 0.12]] as Array[Array]:
			_note(buffer, index * step, 0.9 if is_last else step * 1.1, 392.0 * pow(2.0, (semitone + int(part[0])) / 12.0), phrase[1] as BFSynth.Wave, part[1] as float)
		if is_last:
			_note(buffer, index * step, 0.9, 392.0 * pow(2.0, (semitone - 5) / 12.0), BFSynth.Wave.TRIANGLE, 0.1)
	var result: AudioStreamWAV = _finish(buffer)
	result.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return result


## [calm layer, action layer]
static func compose(id: StringName) -> Array[AudioStreamWAV]:
	var tune: Array = TUNES[id]
	var beat: float = 60.0 / float(tune[0])
	var roots: Array = tune[2]
	var samples: int = int(roots.size() * 4 * beat * RATE)
	var calm: PackedFloat32Array = PackedFloat32Array()
	var action: PackedFloat32Array = PackedFloat32Array()
	calm.resize(samples)
	action.resize(samples)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = tune[3]
	var phrase: Array[int] = []
	for index: int in 16:
		phrase.append(random.randi_range(0, 7) if random.randf() < 0.75 else -1)
	for bar: int in roots.size():
		var root: int = roots[bar]
		var start: float = bar * 4 * beat
		for beat_index: int in 4:
			var at: float = start + beat_index * beat
			_note(calm, at, beat * 0.9, _pitch(tune, root - (0 if beat_index % 2 == 0 else 3), -2), BFSynth.Wave.TRIANGLE, 0.2)
			_drum(action, at, beat_index % 2 == 1)
			_drum(action, at + beat * 0.5, false, 0.35)
			for half: int in 2:
				_note(action, at + half * beat * 0.5, beat * 0.22, _pitch(tune, root + [0, 2, 4, 2][(beat_index * 2 + half) % 4], 0), BFSynth.Wave.SQUARE, 0.06)
		for step: int in [0, 2, 4] as Array[int]:
			_note(calm, start, beat * 3.9, _pitch(tune, root + step, -1), BFSynth.Wave.SINE, 0.07)
		for index: int in 8:
			# The second half of the tune answers the first.
			var note: int = phrase[(index + (bar % 2) * 8) % 16]
			if note >= 0:
				var step: int = note if index % 4 != 0 else root + [0, 2, 4][note % 3]
				_note(calm, start + index * beat * 0.5, beat * 0.48, _pitch(tune, step, 0), tune[4] as BFSynth.Wave, 0.09)
	return [_finish(calm), _finish(action)]


static func _pitch(tune: Array, step: int, octave: int) -> float:
	var scale: Array = tune[1]
	var semitone: int = scale[posmod(step, scale.size())] + 12 * floori(float(step) / scale.size())
	return 392.0 * pow(2.0, semitone / 12.0 + octave)


static func _note(buffer: PackedFloat32Array, start: float, seconds: float, frequency: float, wave: BFSynth.Wave, volume: float) -> void:
	var first: int = int(start * RATE)
	var count: int = mini(int(seconds * RATE), buffer.size() - first)
	var phase: float = 0.0
	var step: float = frequency / RATE
	var fade: float = 1.0 / count
	for index: int in count:
		phase += step
		if phase >= 1.0:
			phase -= 1.0
		var envelope: float = minf(index * 0.004, 1.0) * (1.0 - index * fade)
		buffer[first + index] += BFSynth.sample(wave, phase) * envelope * volume


static func _drum(buffer: PackedFloat32Array, start: float, is_snare: bool, volume: float = 1.0) -> void:
	var first: int = int(start * RATE)
	var count: int = mini(int(0.12 * RATE), buffer.size() - first)
	for index: int in count:
		var fade: float = 1.0 - float(index) / count
		var value: float = (randf() - 0.5) * 0.5 if is_snare or volume < 1.0 else sin(index * 0.03 * (0.3 + fade)) * 0.6
		buffer[first + index] += value * fade * fade * volume * 0.5


static func _finish(buffer: PackedFloat32Array) -> AudioStreamWAV:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(buffer.size() * 2)
	for index: int in buffer.size():
		bytes.encode_s16(index * 2, int(clampf(buffer[index], -1.0, 1.0) * 32000.0))
	var result: AudioStreamWAV = BFSynth.stream(bytes)
	result.loop_mode = AudioStreamWAV.LOOP_FORWARD
	result.loop_end = buffer.size()
	return result
