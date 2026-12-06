extends Node


var enabled: bool = true
var _sounds: Dictionary = {}
var _players: Array = []
var _next: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sounds["pickup"] = _make([[880.0, 0.06], [1320.0, 0.08]], "sine")
	_sounds["ok"] = _make([[660.0, 0.08], [880.0, 0.08], [1320.0, 0.16]], "sine")
	_sounds["wrong"] = _make([[220.0, 0.12], [165.0, 0.2]], "square")
	_sounds["hit"] = _make([[150.0, 0.08], [90.0, 0.22]], "noise")
	_sounds["click"] = _make([[1000.0, 0.03]], "sine")
	_sounds["win"] = _make([[523.0, 0.12], [659.0, 0.12], [784.0, 0.12], [1047.0, 0.35]], "sine")
	# sonidos de cocina
	_sounds["chop"] = _make([[2400.0, 0.025], [300.0, 0.05]], "noise")
	_sounds["sizzle"] = _make([[3000.0, 0.25]], "noise")
	_sounds["pour"] = _make([[420.0, 0.05], [470.0, 0.05]], "sine")
	_sounds["splash"] = _make([[600.0, 0.04], [900.0, 0.05]], "noise")
	_sounds["pop"] = _make([[520.0, 0.04], [780.0, 0.05]], "sine")
	_sounds["ding"] = _make([[1568.0, 0.1], [2093.0, 0.3]], "sine")
	_sounds["shake"] = _make([[1800.0, 0.05]], "noise")
	for i in range(8):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)


func play(sound_name: String) -> void:
	if not enabled or not _sounds.has(sound_name):
		return
	var chosen: AudioStreamPlayer = null
	for p in _players:
		if not p.playing:
			chosen = p
			break
	if chosen == null:
		chosen = _players[_next]
		_next = (_next + 1) % _players.size()
	chosen.stream = _sounds[sound_name]
	chosen.play()


func _make(notes: Array, wave: String) -> AudioStreamWAV:
	var rate: int = 22050
	var data: PackedByteArray = PackedByteArray()
	for n in notes:
		var freq: float = n[0]
		var dur: float = n[1]
		var count: int = int(rate * dur)
		for i in range(count):
			var t: float = float(i) / float(rate)
			var env: float = 1.0 - float(i) / float(count)
			var v: float = 0.0
			if wave == "square":
				v = 1.0 if sin(TAU * freq * t) >= 0.0 else -1.0
			elif wave == "noise":
				v = randf_range(-1.0, 1.0)
			else:
				v = sin(TAU * freq * t)
			var s: int = int(clampf(v * env * 0.35, -1.0, 1.0) * 32767.0)
			data.append(s & 0xFF)
			data.append((s >> 8) & 0xFF)
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream
