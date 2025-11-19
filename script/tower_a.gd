extends Node2D

class_name Tower

# Variables yang akan di-set dari CSV
var tower_type: String = "Stove_Cannon"
var bullet_speed = 250.0
var bullet_damage = 5.0
var cooldown = 1.0
var range_radius = 150.0
var upgrade_cost_level2 = 50
var upgrade_cost_level3 = 100

# References
var target
var can_shoot = true
@export var bullet_scene: PackedScene
var enemies_in_area : Array = []

@onready var head: Sprite2D = $Head
@onready var panel_upgrade: Panel = $Panel
@onready var area: Area2D = $Sight
@onready var collision: CollisionShape2D = $Sight/CollisionShape2D

# Upgrade system
var head_texture_level1: Texture2D
var head_texture_level2: Texture2D
var head_texture_level3: Texture2D
var upgrade_level := 1

var is_dragging = false
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	panel_upgrade.visible = false
	ClickManager.connect("screen_clicked", Callable(self, "_on_screen_clicked"))

func setup_range_collision():
	# Setup area collision berdasarkan range_radius dari CSV
	if collision and collision.shape is CircleShape2D:
		collision.shape.radius = range_radius
		
func _process(delta: float) -> void:
	if is_dragging:
		return
		
	if is_instance_valid(target):
		head.look_at(target.global_position)
		head.rotation += deg_to_rad(90)
		if can_shoot:
			_shoot()
	else:
		_update_target()

func _shoot():
	can_shoot = false
	
	var bullet = bullet_scene.instantiate()
	var aim = $Aim
	
	bullet.global_position = aim.global_position
	bullet.rotation = (target.global_position - aim.global_position).angle()
	
	# Kirim target ke peluru
	bullet.target = target
	bullet.damage = bullet_damage
	bullet.speed = bullet_speed
	
	match tower_type:
		"freeze":
			if bullet.has_method("set_freeze_duration"):
				bullet.set_freeze_duration(2.0)  # 2 detik freeze
				
	get_tree().get_root().add_child(bullet)
	
	await get_tree().create_timer(cooldown).timeout
	can_shoot = true
	
func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		enemies_in_area.append(body)
		#if enemies_in_area.size() == 1:
			#print("Musuh Terdeteksi")
		if target == null:
			_update_target()

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		enemies_in_area.erase(body)
		if body == target:
			_update_target()
		#if enemies_in_area.is_empty():
			#area.visible = false

func _update_target():
	if enemies_in_area.size()>0:
		target = enemies_in_area[0]
	else:
		target = null

func _on_shape_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_mask == 1: 
		panel_upgrade.visible = true

func _on_screen_clicked(pos: Vector2) -> void:
	if panel_upgrade.visible:
		var panel_rect = panel_upgrade.get_global_rect()
		# Kalau klik di luar panel → tutup panel
		if not panel_rect.has_point(pos):
			panel_upgrade.visible = false

func _on_texture_button_pressed() -> void:
	var upgrade_cost = get_upgrade_cost()
	if GameManager.coin >= upgrade_cost:
		GameManager.coin -= upgrade_cost
		GameManager.emit_signal("update_coin", GameManager.coin)
		
		upgrade_level += 1
		apply_upgrade_stats()
		print("Tower ", tower_type, " upgraded to level ", upgrade_level)
		
func get_upgrade_cost() -> int:
	match upgrade_level:
		1: return upgrade_cost_level2
		2: return upgrade_cost_level3
		_: return 99999  # Max level

func apply_upgrade_stats():
	match upgrade_level:
		2:
			match tower_type:
				"Stove_Cannon":
					bullet_damage *= 1.5
					cooldown *= 0.9
				"Chilli_Launcher":
					bullet_damage *= 1.8
					range_radius *= 1.2
				"Ice_Chiller":
					cooldown *= 0.7
					bullet_damage *= 1.3
			
			if head_texture_level2:
				head.texture = head_texture_level2             
		3:
			# Level 3 upgrade  
			match tower_type:
				"Stove_Cannon":
					bullet_damage *= 1.5
					cooldown *= 0.9
				"Chilli_Launcher":
					bullet_damage *= 1.8
					range_radius *= 1.2
				"Ice_Chiller":
					cooldown *= 0.7
					bullet_damage *= 1.3
			if head_texture_level3:
				head.texture = head_texture_level3
				
func _on_texture_button_2_pressed() -> void:
	print("range")


func _on_texture_button_3_pressed() -> void:
	print("damage")
	
func start_drag():
	is_dragging = true
	process_mode = Node.PROCESS_MODE_DISABLED 

func stop_drag():
	is_dragging = false
	process_mode = Node.PROCESS_MODE_INHERIT
	
func setup_from_data(tower_type: String, data: Dictionary):
	self.tower_type = tower_type
	self.bullet_speed = data.get("bullet_speed", 250.0)
	self.bullet_damage = data.get("bullet_damage", 5.0)
	self.cooldown = data.get("cooldown", 1.0)
	self.range_radius = data.get("range_radius", 150.0)
	self.upgrade_cost_level2 = data.get("upgrade_cost_level2", 50)
	self.upgrade_cost_level3 = data.get("upgrade_cost_level3", 100)
	
	# Update collision shape
	call_deferred("setup_range_collision")
