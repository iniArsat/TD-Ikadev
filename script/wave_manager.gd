extends Node

@export var path_spawners: Array[NodePath] = []
@export var initial_wave_delay := 15.0

# Export time settings di Inspector
@export var time_between_enemies := 1.0
@export var time_between_waves := 15.0

# Variasi enemy
@export var enemy_Grease_Rat_scene: PackedScene
@export var enemy_Squirrel_Fire_scene: PackedScene
@export var enemy_Monkey_scene: PackedScene

# CSV Configuration
@export var wave_csv_path: String = "res://data/wave_data.csv"
@export var enemy_csv_path: String = "res://data/enemy_data.csv"

signal victory_achieved()
signal wave_changed(current_wave: int, total_waves: int)

var waves = []
var enemy_data = {}
var current_wave = 0
var spawning = false
var active_enemies: Array = []
var wave_timer: Timer

func _ready():
	wave_timer = Timer.new()
	add_child(wave_timer)
	
	# Load data dari CSV
	load_data_from_csv()
	
	start_initial_wave()

func load_data_from_csv():
	var csv_data = CSVWaveLoader.load_waves_from_csv(wave_csv_path)
	if csv_data.size() > 0:
		waves = CSVWaveLoader.convert_to_wave_format(csv_data)
		print("✅ Loaded ", waves.size(), " waves from CSV")
	else:
		# Fallback ke data default jika CSV gagal load
		setup_default_waves()
		print("⚠️ Using default waves data")
	enemy_data = EnemyCSVLoader.load_enemy_data_from_csv(enemy_csv_path)
	print("✅ Loaded ", enemy_data.size(), " enemy types from CSV")
	
	wave_changed.emit(current_wave + 1, waves.size())

func setup_default_waves():
	waves = [
		{
			"enemies": [
				{"type": "Grease_Rat", "count": 5},
				{"type": "Squirrel_Fire", "count": 1}
			]
		}
	]

func start_initial_wave():
	await get_tree().create_timer(initial_wave_delay).timeout
	start_next_wave()

func start_next_wave():
	if spawning:
		return
	if current_wave >= waves.size():
		print("✅ Semua wave selesai")
		victory_achieved.emit() 
		return

	spawning = true
	print("🚀 Wave ", current_wave + 1, " mulai!")

	var wave_data = waves[current_wave]
	wave_changed.emit(current_wave + 1, waves.size())
	await spawn_wave(wave_data)

	# Tunggu semua musuh mati
	await wait_until_all_enemies_dead()
	print("✅ Semua musuh di wave ", current_wave + 1, " telah dikalahkan!")

	current_wave += 1
	spawning = false

	if current_wave >= waves.size():
		print("🎉 VICTORY! Semua %d wave berhasil dikalahkan!" % waves.size())
		victory_achieved.emit()
	else:
		# Masih ada wave berikutnya
		print("⏳ Menunggu %d detik sebelum wave %d/%d..." % [time_between_waves, current_wave + 1, waves.size()])
		await get_tree().create_timer(time_between_waves).timeout
		start_next_wave()

func spawn_wave(wave_data: Dictionary):
	var spawner_nodes = []
	for spawner_path in path_spawners:
		spawner_nodes.append(get_node(spawner_path))
	var enemies_data = wave_data.get("enemies", [])

	for enemy_group in enemies_data:
		var enemy_type = enemy_group["type"]
		var count = enemy_group["count"]

		for i in range(count):
			var spawner_index = i % spawner_nodes.size()
			var enemy = spawn_enemy(enemy_type, spawner_nodes[spawner_index])
			if enemy:
				active_enemies.append(enemy)
				enemy.connect("tree_exited", Callable(self, "_on_enemy_died").bind(enemy))

			await get_tree().create_timer(time_between_enemies).timeout

func spawn_enemy(enemy_type: String, spawner: Node) -> Node:
	if not enemy_data.has(enemy_type):
		#push_error("Enemy type not found in CSV: " + enemy_type)
		return null
	
	var enemy_info = enemy_data[enemy_type]
	var enemy_scene_path = enemy_info["scene_path"]
	
	# Load scene dari path
	var enemy_scene = load(enemy_scene_path)
	if enemy_scene == null:
		push_error("Failed to load enemy scene: " + enemy_scene_path)
		return null
	
	var enemy = enemy_scene.instantiate()
	
	# Set stats ke enemy dari CSV data
	enemy.health = enemy_info["health"]
	enemy.speed = enemy_info["speed"]
	enemy.coin_reward = enemy_info["coin_reward"]
	enemy.dps_damage = enemy_info["dps_damage"]
	
	var temp_path = spawner.path_scene.instantiate()
	spawner.add_child(temp_path)
	
	var follow = temp_path.get_node("PathFollow2D")
	follow.add_child(enemy)
	
	return enemy

func _on_enemy_died(enemy):
	if enemy in active_enemies:
		active_enemies.erase(enemy)

func wait_until_all_enemies_dead():
	while active_enemies.size() > 0:
		await get_tree().process_frame

func reset_wave_manager():
	current_wave = 0
	spawning = false
	active_enemies.clear()
	wave_changed.emit(current_wave + 1, waves.size())
	# Hentikan semua timer yang sedang berjalan
	if wave_timer:
		wave_timer.stop()
