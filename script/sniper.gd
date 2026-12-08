extends CharacterBody2D

var player: CharacterBody2D
var afterShoot = false
var alive = true
var detect = false

const AIM_TIME = 2.0
const AFTER_SHOOT_TIME = 2.0
var timer = AIM_TIME

var history: Array = []

@export var bullet_scene: PackedScene

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	# Les données pour remonté le temp
	if player.rewinding:
		compute_rewind()
		return

	record_state()

	if not alive:
		return
	
	if detect == true:
		timer -= delta

	if not afterShoot:
		$ancre.look_at(player.global_position)
		if timer <= 0 and detect == true and has_line_of_sight():
			shoot()
			afterShoot = true
			timer = AFTER_SHOOT_TIME
	else:
		if timer <= 0:
			afterShoot = false
			timer = AIM_TIME
			
	move_and_slide()

# Tire snipe
func shoot():
	await get_tree().create_timer(0.3).timeout
	var bullet = bullet_scene.instantiate()
	get_parent().add_child(bullet)
	bullet.global_position = $ancre/sniper.global_position
	bullet.rotation = $ancre.global_rotation
	bullet.direction = Vector2.RIGHT.rotated($ancre.global_rotation)
	bullet.shooter = self
	bullet.max_history = player.max_history()


# Reçoit les dégâts des balles du joueur
func take_damage():
	set_alive(false)

func set_alive(value: bool):
	alive = value
	visible = value
	$CollisionShape2D.set_deferred("disabled", not value)


# Enregistre l'état de l'ennemi à chaque frame
func record_state():
	if history.size() >= player.max_history():
		history.pop_front()
	history.append({
		"aim": $ancre.rotation,
		"timer": timer,
		"after_shoot": afterShoot,
		"alive": alive,
	})

# Remonte dans le temp
func compute_rewind() -> void:
	if history.is_empty():
		return
	var s = history.pop_back()
	$ancre.rotation = s.aim
	timer = s.timer
	afterShoot = s.after_shoot
	set_alive(s.alive)


func _on_detect_body_entered(body: Node2D) -> void:
	if body == player:
		detect = true


func _on_detect_body_exited(body: Node2D) -> void:
	if body == player:
		detect = false
		timer = AIM_TIME


func has_line_of_sight() -> bool:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		$ancre/sniper.global_position,
		player.global_position
	)
	query.exclude = [self.get_rid()]
	query.collision_mask = 1
	var result := space.intersect_ray(query)
	if result.is_empty():
		return true
	return result.collider == player
