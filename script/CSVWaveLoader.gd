extends Node

class_name CSVWaveLoader

static func load_waves_from_csv(file_path: String) -> Array:
	var waves_array = []
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_error("Failed to load CSV file: " + file_path)
		return waves_array
	
	# Baca header
	var header = file.get_csv_line()
	
	while not file.eof_reached():
		var line = file.get_csv_line()
		if line.size() >= 2 and line[0] != "":
			var wave_num = int(line[0])
			var enemies = []
			
			# Process semua kolom setelah wave number (kolom 1 sampai akhir)
			for i in range(1, line.size()):
				if line[i] != "":
					var parts = line[i].split(":")
					if parts.size() == 2:
						enemies.append({
							"type": parts[0],
							"count": int(parts[1])
						})
			
			waves_array.append({
				"wave": wave_num,
				"enemies": enemies
			})
	
	file.close()
	return waves_array

static func convert_to_wave_format(csv_data: Array) -> Array:
	# Langsung return array yang sudah diformat
	var waves_array = []
	for data in csv_data:
		waves_array.append({
			"enemies": data["enemies"]
		})
	
	# Sort berdasarkan wave number (optional)
	waves_array.sort_custom(func(a, b): return waves_array.find(a) < waves_array.find(b))
	
	return waves_array
