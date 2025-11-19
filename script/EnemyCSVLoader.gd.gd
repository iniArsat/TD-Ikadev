extends Node

class_name EnemyCSVLoader

static func load_enemy_data_from_csv(file_path: String) -> Dictionary:
	var enemy_data_dict = {}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_error("Failed to load enemy CSV file: " + file_path)
		return enemy_data_dict
	
	# Baca header
	var headers = file.get_csv_line()
	
	# Baca data
	while not file.eof_reached():
		var line = file.get_csv_line()
		if line.size() >= headers.size() and line[0] != "":
			var enemy_type = line[0]
			var data = {
				"scene_path": line[1],
				"health": float(line[2]),
				"speed": float(line[3]),
				"coin_reward": int(line[4]),
				"dps_damage": int(line[5])
			}
			enemy_data_dict[enemy_type] = data
	
	file.close()
	return enemy_data_dict

# Fungsi untuk load scene dari path
static func load_enemy_scene(scene_path: String) -> PackedScene:
	var scene = load(scene_path)
	if scene == null:
		push_error("Failed to load enemy scene: " + scene_path)
	return scene
