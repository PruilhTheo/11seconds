extends CharacterBody2D

const SPEED = 200.0
const ACCEL = 5.0
const JUMP_VELOCITY = -600.0
const SHOOT_INTERVAL = 1

var cour = false
var peur = false
var detect = false
var alive = true
var timer = SHOOT_INTERVAL

var player: CharacterBody2D = null
var history: Array = []

@export var bullet_scene: PackedScene 

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if not player:
		return

	# Rewind
	if player.rewinding:
		compute_rewind()
		return

	record_state()

	if not alive:
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	# Vise toujours le joueur
	$ancre.look_at(player.global_position)

	# Tir toutes les 2 secondes
	if detect:
		timer -= delta
		if timer <= 0:
			if has_line_of_sight():
				shoot()
				timer = SHOOT_INTERVAL

	# Déplacement
	var target_vx := 0.0
	var dir := 0.0
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 5.0:
		dir = signf(dx)
		if cour:
			target_vx = dir * SPEED
		elif peur:
			target_vx = -dir * SPEED

	# Saut si bloqué
	if (cour or peur) and is_on_floor() and is_on_wall() and dir != 0.0:
		velocity.y = JUMP_VELOCITY

	velocity.x = lerpf(velocity.x, target_vx, 1.0 - exp(-ACCEL * delta))

	move_and_slide()


func shoot():
	var bullet = bullet_scene.instantiate()
	get_parent().add_child(bullet)
	bullet.global_position = $ancre/sniper/tip.global_position
	bullet.rotation = $ancre.global_rotation
	bullet.direction = Vector2.RIGHT.rotated($ancre.global_rotation)
	bullet.shooter = self
	bullet.max_history = player.max_history()


func take_damage():
	set_alive(false)

func set_alive(value: bool):
	alive = value
	visible = value
	$CollisionShape2D.set_deferred("disabled", not value)


func record_state():
	if history.size() >= player.max_history():
		history.pop_front()
	history.append({
		"pos": global_position,
		"vel": velocity,
		"aim": $ancre.rotation,
		"timer": timer,
		"alive": alive,
		"cour": cour,
		"peur": peur,
	})

func compute_rewind() -> void:
	if history.is_empty():
		return
	var s = history.pop_back()
	global_position = s.pos
	velocity = s.vel
	$ancre.rotation = s.aim
	timer = s.timer
	cour = s.cour
	peur = s.peur
	set_alive(s.alive)


func _on_detect_body_entered(body: Node2D) -> void:
	if body == player:
		detect = true
		cour = true

func _on_detect_body_exited(body: Node2D) -> void:
	if body == player:
		detect = false
		cour = false
		timer = SHOOT_INTERVAL


func _on_fear_body_entered(body: Node2D) -> void:
	if body == player:
		peur = true
		cour = false

func _on_fear_body_exited(body: Node2D) -> void:
	if body == player:
		peur = false
		cour = true

func has_line_of_sight() -> bool:
	var space := get_world_2d().direct_space_state
	var from: Vector2 = $ancre/sniper.global_position
	var to: Vector2 = player.global_position

	var exclude: Array[RID] = [get_rid()]

	while true:
		var query := PhysicsRayQueryParameters2D.create(from, to)
		query.exclude = exclude
		query.collision_mask = 1
		var result := space.intersect_ray(query)

		if result.is_empty():
			return true
		if result.collider == player:
			return true

		# Truc du groupe way
		if result.collider is Node and result.collider.is_in_group("way"):
			exclude.append(result.rid)
			continue

		# Autre chose
		return false

	return false
