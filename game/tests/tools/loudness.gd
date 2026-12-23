extends SceneTree
## Đo đỉnh và RMS của các tệp âm thanh trận (giải mã bằng Godot, không nghe bằng tai).
## godot --headless --path game -s res://tests/tools/loudness.gd

const FILES: Array[String] = ["hit", "equip", "windup", "victory", "defeat", "battle"]


func _initialize() -> void:
	var rate := AudioServer.get_mix_rate()
	for file: String in FILES:
		var stream: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % file)
		stream.loop = false
		var playback := stream.instantiate_playback()
		playback.start()
		var frames := playback.mix_audio(1.0, int(stream.get_length() * rate))
		var peak := 0.0
		var sum := 0.0
		# RMS theo cửa sổ 50 ms: lấy cửa sổ to nhất, để khoảng lặng không kéo số xuống.
		var window := int(rate * 0.05)
		var loudest := 0.0
		var part := 0.0
		for i: int in frames.size():
			var value := (frames[i].x + frames[i].y) * 0.5
			peak = maxf(peak, absf(value))
			sum += value * value
			part += value * value
			if (i + 1) % window == 0 or i == frames.size() - 1:
				loudest = maxf(loudest, part / window)
				part = 0.0
		print("%-8s %.2f s  đỉnh %6.1f dBFS  RMS %6.1f  RMS 50 ms to nhất %6.1f  mẫu đầu %.4f cuối %.4f" % [file,
				stream.get_length(), linear_to_db(peak), linear_to_db(sqrt(sum / maxi(1, frames.size()))),
				linear_to_db(sqrt(loudest)), frames[0].x, frames[frames.size() - 1].x])
	quit(0)
