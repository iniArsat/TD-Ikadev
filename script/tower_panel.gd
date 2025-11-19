extends Panel

@export var tower_csv_path: String = "res://data/tower_data.csv"
@onready var tidak_cukup: Label = $TidakCukup

var tower_data = {}
var temp_tower = null
var is_dragging = false
@export var selected_tower_type: String = "Stove_Cannon"

func _ready():
	load_tower_data()
"res://scene/tower_a.tscn"
func load_tower_data():
	tower_data = TowerCSVLoader.load_tower_data_from_csv(tower_csv_path)
	if tower_data.size() > 0:
		print("✅ Loaded ", tower_data.size(), " tower types from CSV")
	else:
		push_error("Failed to load tower data from CSV")

func get_tower_cost(tower_type: String) -> float:
	if tower_data.has(tower_type):
		return tower_data[tower_type].get("base_cost", 100)
	return 9999

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var tower_cost = get_tower_cost(selected_tower_type)
			if GameManager.coin >= tower_cost:
				spawn_tower_drag()
			else:
				print("Koin tidak cukup untuk membeli tower!")
				show_not_enough_coin_label()
		
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			release_tower()
	
	elif event is InputEventMouseMotion and is_dragging and temp_tower:
		temp_tower.global_position = event.global_position

func spawn_tower_drag():
	if not tower_data.has(selected_tower_type):
		push_error("Tower type not found: " + selected_tower_type)
		return
	
	var tower_info = tower_data[selected_tower_type]
	var tower_scene_path = tower_info["scene_path"]
	
	var tower_scene = load(tower_scene_path)
	if tower_scene == null:
		push_error("Failed to load tower scene: " + tower_scene_path)
		return
	
	temp_tower = tower_scene.instantiate()
	add_child(temp_tower)
	temp_tower.process_mode = Node.PROCESS_MODE_DISABLED
	
	# Setup tower data dari CSV
	if temp_tower.has_method("setup_from_data"):
		temp_tower.setup_from_data(selected_tower_type, tower_info)
	
	if temp_tower.has_method("start_drag"):
		temp_tower.start_drag()
	is_dragging = true

func release_tower():
	if temp_tower:
		print("Tower dilepas")
		if is_valid_drop_position(temp_tower.global_position):
			var drop_position = temp_tower.global_position
			var tower_cost = get_tower_cost(selected_tower_type)
			
			# Kurangi koin
			GameManager.coin -= tower_cost
			GameManager.emit_signal("update_coin", GameManager.coin)
			
			var main_scene = get_tree().current_scene
			if main_scene and main_scene.has_node("Towers"):
				var towers_parent = main_scene.get_node("Towers")
				
				remove_child(temp_tower)
				towers_parent.add_child(temp_tower)
				temp_tower.global_position = drop_position
				
				print("✅ Tower ", selected_tower_type, " berhasil dipasang")
			else:
				push_warning("⚠️ Node 'Towers' tidak ditemukan")
				temp_tower.queue_free()
			
			temp_tower.process_mode = Node.PROCESS_MODE_INHERIT
			if temp_tower.has_method("stop_drag"):
				temp_tower.stop_drag()
		else:
			print("Drop di area tidak valid → tower dihapus")
			temp_tower.queue_free()
		temp_tower = null
	is_dragging = false

func is_valid_drop_position(pos: Vector2) -> bool:
	for area in GameManager.valid_drop_areas:
		if area is Area2D:
			var polygon = area.get_node_or_null("CollisionPolygon2D")
			if polygon and polygon.polygon.size() > 0:
				var local_pos = area.to_local(pos)
				return Geometry2D.is_point_in_polygon(local_pos, polygon.polygon)
	return false
	
func show_not_enough_coin_label():
	tidak_cukup.visible = true
	tidak_cukup.modulate.a = 1.0
	var tween = create_tween()
	tween.tween_property(tidak_cukup, "modulate:a", 0.0, 1.5)
	await tween.finished
	tidak_cukup.visible = false

# Fungsi untuk UI buttons memilih tower type
func set_tower_type(tower_type: String):
	if tower_data.has(tower_type):
		selected_tower_type = tower_type
		print("Selected tower: ", tower_type)
	else:
		push_error("Tower type not found: " + tower_type)
