extends Node2D

class_name Enemy

# Tetap menggunakan @export variables untuk di-set dari CSV
@export var health := 0.0
@export var speed := 0.0
@export var coin_reward := 0.0
@export var dps_damage := 0.0

var current_health := 0.0
@onready var health_bar: ProgressBar = $HealthBar
var hide_timer := 0.0
var hide_delay := 2.0

var reached_end := false
var dps_timer := 0.0
var dps_interval := 1.0
var is_attacking_base := false

var is_frozen := false
var freeze_timer := 0.0
var original_speed := 0.0

var is_slowed := false
var slow_timer := 0.0
var slow_multiplier := 1.0

func _ready():
	call_deferred("apply_csv_values")

func apply_csv_values():
	# Force set current_health berdasarkan health (yang sudah di-set dari CSV)
	current_health = health
	original_speed = speed
	
	# Setup health bar
	if health_bar:
		health_bar.max_value = health
		health_bar.value = current_health
		health_bar.visible = false
		
func _process(delta: float) -> void:
	if is_frozen:
		freeze_timer -= delta
		if freeze_timer <= 0:
			unfreeze()
	if is_slowed:
		slow_timer -= delta
		if slow_timer <= 0:
			remove_slow()
			
	if not reached_end and not is_frozen:
		get_parent().set_progress(get_parent().get_progress() + speed * delta)
		health_bar.rotation = 0
		
		if get_parent().get_progress_ratio() >= 0.99:
			_reach_base()
			
	if health_bar.visible:
		hide_timer -= delta
		if hide_timer <= 0:
			health_bar.visible = false
			
	if is_attacking_base:
		dps_timer -= delta
		if dps_timer <= 0:
			_attack_base()
			dps_timer = dps_interval
			
func _reach_base() -> void:
	reached_end = true
	is_attacking_base = true
	dps_timer = dps_interval

func _attack_base() -> void:
	GameManager._take_damage(dps_damage)
	
func take_damage(amount: int) -> void:
	current_health -= amount
	current_health = max(current_health, 0)
	health_bar.value = current_health
	health_bar.visible = true
	hide_timer = hide_delay
	
	if current_health <= 0:
		die()

func apply_freeze(duration: float):
	if is_frozen:
		freeze_timer = duration
	else:
		is_frozen = true
		freeze_timer = duration
		speed = 0.0

func apply_slow(slow_power: float, duration: float):
	if is_slowed:
		slow_timer = duration
		# Update slow multiplier jika slow yang baru lebih kuat
		if (1.0 - slow_power) < slow_multiplier:
			slow_multiplier = 1.0 - slow_power
			speed = original_speed * slow_multiplier
	else:
		is_slowed = true
		slow_timer = duration
		slow_multiplier = 1.0 - slow_power
		speed = original_speed * slow_multiplier

func unfreeze():
	is_frozen = false
	if is_slowed:
		speed = original_speed * slow_multiplier
	else:
		speed = original_speed

func remove_slow():
	is_slowed = false
	slow_multiplier = 1.0
	speed = original_speed

	
func die() -> void:
	GameManager._add_coin(coin_reward)
	queue_free()
