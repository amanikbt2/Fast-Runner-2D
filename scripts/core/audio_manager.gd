extends Node

var player: AudioStreamPlayer
var music_volume: float = 0.7

func _ready() -> void:
	player = AudioStreamPlayer.new()
	player.name = "GeneratedTonePlayer"
	add_child(player)

func _exit_tree() -> void:
	if is_instance_valid(player):
		player.stop()
		player.stream = null
		player.free()

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)

func play_tone(frequency: float = 660.0, duration: float = 0.09) -> void:
	if SaveManager.sfx_volume <= 0.001: return
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	var count := int(stream.mix_rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var fade := 1.0 - float(i) / float(count)
		var sample := int(sin(TAU * frequency * float(i) / float(stream.mix_rate)) * fade * 7000.0)
		bytes[i * 2] = sample & 0xff
		bytes[i * 2 + 1] = (sample >> 8) & 0xff
	stream.data = bytes
	player.stream = stream
	player.volume_db = linear_to_db(maxf(SaveManager.sfx_volume, 0.001))
	player.play()
