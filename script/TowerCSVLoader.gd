extends Node

class_name TowerCSVLoader

static func load_tower_data_from_csv(file_path: String) -> Dictionary:
	var tower_data_dict = {}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_error("Failed to load tower CSV file: " + file_path)
		return tower_data_dict
	
	# Baca header
	var headers = file.get_csv_line()
	
	# Baca data
	while not file.eof_reached():
		var line = file.get_csv_line()
		if line.size() >= headers.size() and line[0] != "":
			var tower_type = line[0]
			var data = {
				"scene_path": line[1],
				"bullet_speed": float(line[2]),
				"bullet_damage": float(line[3]),
				"cooldown": float(line[4]),
				"range_radius": float(line[5]),
				"base_cost": int(line[6]),
				"upgrade_cost_level2": int(line[7]),
				"upgrade_cost_level3": int(line[8])
			}
			tower_data_dict[tower_type] = data
	
	file.close()
	return tower_data_dict

static func load_tower_scene(scene_path: String) -> PackedScene:
	var scene = load(scene_path)
	if scene == null:
		push_error("Failed to load tower scene: " + scene_path)
	return scene
