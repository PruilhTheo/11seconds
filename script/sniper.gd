extends CharacterBody2D

var player: CharacterBody2D
var afterShoot = false
var alive = true
var detect = false
var was_rewinding = false
var shoot_en_cours = false

const AIM_TIME = 1.0
const AFTER_SHOOT_TIME = 1.5
const ACCEL = 5.0
var timer = AIM_TIME

var history: Array = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var ancre: Node2D = $ancre
@onready var flip: Node2D = $ancre/flip

@export var bullet_scene: PackedScene

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	$mouv.play("idle")

func _physics_process(delta: float) -> void:
	if player.rewinding:
		was_rewinding = true
		compute_rewind()
		return

	# Premiere frame apres le rewind
	if was_rewinding:
		was_rewinding = false
		end_rewind()

	if not is_on_floor():
		velocity += get_gravity() * delta

	record_state()

	if not alive:
		velocity.x = lerpf(velocity.x, 0.0, 1.0 - exp(-ACCEL * delta))
		move_and_slide()
		return

	# Line of sight
	var voit := detect and has_line_of_sight()
	$ancre/flip/scope.visible = voit

	if not afterShoot:
		ancre.look_at(player.global_position)
		$ancre/flip/scope.color = "red"
		if voit:
			timer -= delta
			if timer <= 0:
				shoot()
				afterShoot = true
				timer = AFTER_SHOOT_TIME
		else:
			# Perd la vue 
			timer = AIM_TIME
	else:
		# Cooldown tir 
		timer -= delta
		if timer <= 0:
			afterShoot = false
			timer = AIM_TIME

	update_flip()
	move_and_slide()

# Tire
func shoot():
	$ancre/flip/scope.color = "white"
	await get_tree().create_timer(0.3).timeout

	if not alive or player.rewinding:
		return
	$shoot.play("shoot")
	var bullet = bullet_scene.instantiate()
	get_parent().add_child(bullet)
	bullet.global_position = $ancre/flip/sniper/tip.global_position
	bullet.rotation = ancre.global_rotation
	bullet.direction = Vector2.RIGHT.rotated(ancre.global_rotation)
	bullet.shooter = self
	bullet.max_history = player.max_history()


func update_flip() -> void:
	var vise_gauche := cos(ancre.rotation) < 0.0
	sprite.flip_h = vise_gauche
	flip.scale.y = -1 if vise_gauche else 1


func take_damage():
	set_alive(false)

func set_alive(value: bool):
	alive = value
	$CollisionShape2D.set_deferred("disabled", not value)
	if value:
		$ancre/flip/sniper.visible = true
		if not $mouv.is_playing():
			$mouv.play("idle")
	else:
		$mouv.stop()
		$shoot.stop()
		$ancre/flip/sniper.visible = false
		$ancre/flip/scope.visible = false
		sprite.frame = 3


# Enregistre l'état de l'ennemi à chaque frame
func record_state():
	if history.size() >= player.max_history():
		history.pop_front()

	var shoot_anim := ""
	var shoot_pos := 0.0
	if $shoot.is_playing():
		shoot_anim = $shoot.current_animation
		shoot_pos = $shoot.current_animation_position

	history.append({
		"pos": global_position,
		"vel": velocity,
		"aim": ancre.rotation,
		"timer": timer,
		"after_shoot": afterShoot,
		"alive": alive,
		"shoot_anim": shoot_anim,
		"shoot_pos": shoot_pos,
	})

# Remonte dans le temp
func compute_rewind() -> void:
	if history.is_empty():
		return
	var s = history.pop_back()
	$ancre/flip/scope.visible = false
	global_position = s.pos
	velocity = s.vel
	ancre.rotation = s.aim
	timer = s.timer
	afterShoot = s.after_shoot
	set_alive(s.alive)
	update_flip()

	if s.shoot_anim != "":
		if $shoot.current_animation != s.shoot_anim:
			$shoot.play(s.shoot_anim)
		$shoot.pause()
		$shoot.seek(s.shoot_pos, true)
		shoot_en_cours = true
	else:
		$shoot.stop()
		shoot_en_cours = false

# Fin du rewind
func end_rewind() -> void:
	if shoot_en_cours:
		$shoot.play()
		shoot_en_cours = false


func _on_detect_body_entered(body: Node2D) -> void:
	if body == player:
		detect = true


func _on_detect_body_exited(body: Node2D) -> void:
	if body == player:
		detect = false
		timer = AIM_TIME


func has_line_of_sight() -> bool:
	var space := get_world_2d().direct_space_state
	var from: Vector2 = $ancre/flip/sniper.global_position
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
			
		if result.collider.is_in_group("enemie"):
			exclude.append(result.rid)
			continue

		# Autre chose
		return false

	return false
