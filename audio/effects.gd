extends RefCounted

const RATE := 22050
const MARSH := 4
const ICE := 5
const FOREST := 6
# Jeweils Länge in Sekunden und maximaler linearer Pegel.
const PROFILE := {
	&"room": [5.4, 0.035],
	&"bell": [4.6, 0.115],
	&"step": [0.18, 0.04],
	&"attack": [0.22, 0.075],
	&"warn": [0.59, 0.22],
	&"trap": [0.48, 0.096],
	&"hit": [0.33, 0.19],
	&"blade": [0.23, 0.15],
	&"thrust": [0.17, 0.17],
	&"heavy": [0.32, 0.19],
	&"loot": [0.42, 0.068],
	&"blast": [0.62, 0.075],
}

static var _cache: Dictionary[StringName, Array] = {}
static var _rooms: Dictionary[int, AudioStreamWAV] = {}


static func clip(cue: StringName, variation := 0) -> AudioStreamWAV:
	if cue == &"room":
		return ambience(0)
	if not _cache.has(cue):
		var profile: Array = PROFILE[cue]
		var takes: Array[AudioStreamWAV] = [_render(cue, profile[0], profile[1], 1873)]
		if cue in [&"step", &"attack"]:
			takes.append(_render(cue, profile[0], profile[1], 1874))
		_cache[cue] = takes
	return _cache[cue][variation % _cache[cue].size()]


static func ambience(place: int) -> AudioStreamWAV:
	# Die erste Anfrage beim Spielstart bereitet auch die späteren Ortswechsel vor.
	if _rooms.is_empty():
		var profile: Array = PROFILE[&"room"]
		for index in range(-1, FOREST + 1):
			var samples := _environment(index, roundi(profile[0] * RATE))
			_rooms[index] = _wave(samples, profile[1], true)
	return _rooms.get(place, _rooms[0])


static func _environment(place: int, frames: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1873 + place
	var samples := PackedFloat32Array()
	var overlap := roundi(RATE * 0.18)
	samples.resize(frames + overlap)
	var air := 0.0
	var rumble := 0.0
	var draft := 0.0
	var ember := 0.0
	for i in samples.size():
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		air = lerpf(air, noise, 0.24)
		rumble = lerpf(rumble, air, 0.035)
		match place:
			-1: # Windböen und kurzes Knacken am Dorfherd.
				ember = 0.22 if rng.randf() < 0.00012 else ember * 0.992
				var gust := 0.58 + 0.23 * sin(2.33 * t) + 0.13 * sin(4.65 * t)
				samples[i] = (rumble + air * 0.14) * gust + ember * (air - rumble)
			0: # Leicht anschwellender Hall in der Krypta.
				samples[i] = rumble * (1.0 + 0.3 * sin(TAU * t * 0.37)) + air * 0.05
			1:
				samples[i] = rumble * 0.38 + air * 0.035
			2: # Glutbett und eine Wolke Dampf aus der Ferne.
				ember = 0.18 if rng.randf() < 0.00065 else ember * 0.997
				var steam := smoothstep(1.7, 2.0, t) * smoothstep(4.5, 2.0, t)
				samples[i] = rumble * 0.7 + air * (0.08 + ember) + (noise - air) * 0.11 * steam
			3: # Gedämpfter Luftzug in der Glockenkammer.
				draft = lerpf(draft, rumble, 0.015)
				samples[i] = draft * (1.0 + 0.45 * sin(1.16 * t)) + rumble * 0.12
			MARSH:
				# Wasser unter den Stegen. Die Wellen heben das Schilf an.
				var swell := 0.65 + 0.16 * sin(3.41 * t) + 0.08 * sin(8.15 * t)
				samples[i] = (rumble * 0.69 + air * 0.22) * swell
			ICE:
				# Wind pfeift an einer Spalte, gefolgt von kurzen Eisrissen.
				var gust := 0.64 + 0.26 * sin(t * 2.32) + 0.12 * sin(t * 3.49)
				draft = lerpf(draft, rumble, 0.014)
				var whistle := sin(2270.0 * t + 95.0 * sin(t * 1.16)) * (0.062 + draft)
				samples[i] = (rumble * 0.72 + whistle * gust + air * 0.061) * gust
			FOREST:
				# Trockene Blätter rascheln in kurzen Böen im Unterholz.
				var gust := 0.52 + 0.28 * sin(t * 3.49) + 0.18 * sin(t * 5.82)
				ember = 0.15 * gust if rng.randf() < 0.0016 else ember * 0.995
				draft = lerpf(draft, air, 0.064)
				var leaves := (air - draft) * (gust * 0.19 + ember)
				samples[i] = rumble * 0.62 + leaves + (noise - air) * (0.005 + ember * 0.67)
	if place == 1:
		_drops(samples, rng)
	elif place in [MARSH, ICE]:
		_cracks_and_bubbles(samples, rng, place == ICE)
	# Überhang und Anfang mit gleicher Leistung überblenden, ohne Pause am Schleifenrand.
	for i in overlap:
		var weight := smoothstep(0.0, overlap, i)
		samples[i] = samples[frames + i] * sqrt(1.0 - weight) + samples[i] * sqrt(weight)
	samples.resize(frames)
	return samples


static func _drops(samples: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	# Eine platzende Luftblase klingt kurz auf, gefolgt von zwei leisen Reflexionen.
	var first := roundi(0.054 * RATE)
	var second := roundi(0.13 * RATE)
	for start: float in [0.82, 2.41, 2.69, 4.77]:
		var offset := roundi(start * RATE)
		var pitch := rng.randf_range(680.0, 1150.0)
		var gain := rng.randf_range(0.11, 0.18)
		for i in mini(roundi(0.17 * RATE), samples.size() - second - offset):
			var t := float(i) / RATE
			var splash := rng.randf_range(-0.45, 0.45) * exp(-270.0 * t)
			var drop := sin(TAU * t * (pitch + 2800.0 * t)) * exp(-48.0 * t)
			var wave := gain * (splash + drop)
			samples[offset + i] += wave
			samples[offset + i + first] += wave * 0.32
			samples[offset + i + second] += wave * 0.15


static func _cracks_and_bubbles(samples: PackedFloat32Array, rng: RandomNumberGenerator, ice: bool) -> void:
	for j in (5 if ice else 37):
		var length := roundi(RATE * rng.randf_range(0.055, 0.19))
		var start := rng.randi_range(0, samples.size() - length)
		var pitch := rng.randf_range(730, 1650) if ice else rng.randf_range(250, 790)
		var weight := rng.randf_range(0.079, 0.17) if ice else rng.randf_range(0.04, 0.11)
		var bend := -620.0 if ice else 1790.0
		for i in length:
			var t := float(i) / RATE
			var edge := smoothstep(0.0, 0.002, t) * (1.0 - float(i) / length)
			var crack := rng.randf_range(-1, 1) * exp(-116.0 * t) if ice else 0.0
			var ring := sin(TAU * t * (pitch + bend * t)) * exp(-33.0 * t)
			if ice:
				ring = 0.36 * (ring + sin(TAU * t * pitch * 1.65) * exp(-68.0 * t))
			samples[start + i] += weight * edge * (crack + ring)


static func _render(cue: StringName, duration: float, gain: float, noise_seed: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	var samples := PackedFloat32Array()
	samples.resize(roundi(duration * RATE))
	var air := 0.0
	var grain := 0.0
	var rumble := 0.0
	for i in samples.size():
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		air = lerpf(air, noise, 0.24)
		grain = lerpf(grain, air, 0.21)
		rumble = lerpf(rumble, air, 0.035)
		var edge := smoothstep(0.0, 0.002, t) * smoothstep(0.0, 0.025, duration - t)
		samples[i] = edge * _sample(cue, t, grain, air, rumble)
	return _wave(samples, gain)


static func _wave(samples: PackedFloat32Array, gain: float, loop := false) -> AudioStreamWAV:
	var peak := 0.0
	for value in samples:
		peak = maxf(peak, absf(value))
	var scale := gain * 32767 / peak
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, roundi(samples[i] * scale))
	if loop:
		# Godot 4.8 liest beim Umspringen auch den Wert an loop_end.
		data.append_array(data.slice(0, 2))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples.size()
	return stream


static func _sample(cue: StringName, t: float, grain: float, air: float, rumble: float) -> float:
	var phase := TAU * t
	match cue:
		&"bell":
			# Leicht versetzte Schwingungen der Bronze schweben gegeneinander.
			var body := sin(phase * 109) + 0.44 * sin(phase * 109.74)
			var rim := 0.7 * sin(phase * 228) + 0.5 * sin(phase * 293)
			var clapper := 0.4 * sin(phase * 634) + 0.3 * sin(phase * 1041)
			var strike := air * exp(-32 * t) + clapper * exp(-3.2 * t)
			return body * exp(-0.9 * t) + rim * exp(-1.4 * t) + strike
		&"step":
			# Erst setzt der Absatz auf, dann rollt die Sohle ab.
			var heel := (rumble + 0.58 * grain + 0.16 * sin(phase * 106)) * exp(-51 * t)
			var sole := (rumble + 0.44 * grain) * exp(-1040 * (t - 0.068) ** 2)
			return heel + 0.51 * sole
		&"attack":
			var rush := rumble * exp(-245 * (t - 0.116) ** 2)
			return rush + 0.78 * (grain - rumble) * exp(-720 * (t - 0.083) ** 2)
		&"warn":
			# Beim Anheben schabt der Hammer über unebenen Stein.
			var scrape := grain * (1.0 + 0.38 * sin(phase * (7 + 11 * t)) + 0.22 * sin(phase * 19))
			var stone := sin(phase * 413) + 0.48 * sin(phase * 857)
			return (scrape + stone * (0.045 + rumble)) * sin(t * PI / PROFILE[cue][0])
		&"trap":
			# Vor dem Ausbruch lösen sich zwei kurze Knacklaute aus der Erde.
			var first := exp(-880 * (t - 0.065) ** 2)
			var second := exp(-470 * (t - 0.238) ** 2)
			var rustle := air * (first + second * 0.83)
			return rustle + 0.41 * sin(phase * (127 + 94 * t)) * (first + second)
		&"hit":
			var impact := (grain + 0.16 * sin(phase * 276)) * exp(-52 * t)
			return impact + (rumble + 0.17 * sin(phase * 119)) * exp(-22 * t)
		&"blade":
			# Nach dem Aufprall schwingt der Stahl kurz nach.
			var edge := (grain + 0.22 * sin(phase * 232)) * exp(-42 * t)
			var steel := sin(phase * 914) + 0.8 * sin(phase * 1429) + 0.54 * sin(phase * 2063)
			return edge + steel * (0.09 + rumble) * exp(-18 * t)
		&"thrust":
			# Trockener Anstoß der Spitze mit kurzem Knacken des Schafts.
			var point := grain * exp(-72 * t)
			var shaft := sin(phase * 291) + 0.5 * sin(phase * 637)
			return point + 0.22 * shaft * exp(-49 * t) + rumble * exp(-2400 * (t - 0.038) ** 2)
		&"heavy":
			var thud := rumble + 0.21 * sin(phase * 81) + 0.11 * sin(phase * 173)
			return grain * exp(-65 * t) + thud * exp(-19 * t)
		&"blast":
			var front := sin(phase * (53.0 + 92.0 * exp(-19.0 * t)))
			return grain * exp(-28.0 * t) + (2.7 * rumble + 0.5 * front) * exp(-7.8 * t)
		&"loot":
			return (sin(phase * 1613) + 0.55 * sin(phase * 2526)) * exp(-10 * t)
	return 0.0
