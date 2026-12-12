extends CharacterBody2D

const SPEED = 200.0
const ACCEL = 5.0
const JUMP_VELOCITY = -600.0
const SHOOT_INTERVAL = 1.3

var cour = false
var peur = false
var detect = false
var alive = true
var timer = SHOOT_INTERVAL

var anim_voulue := ""
var was_rewinding := false

var player: CharacterBody2D = null
var history: Array = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var ancre: Node2D = $ancre
@onready var flip: Node2D = $ancre/flip

@export var bullet_scene: PackedScene 

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if not player:
		return

	# Rewind
	if player.rewinding:
		was_rewinding = true
		compute_rewind()
		return

	# Premiere frame apres le rewind
	if was_rewinding:
		was_rewinding = false
		end_rewind()

	record_state()

	if not alive:
		if not is_on_floor():
			velocity += get_gravity() * delta
		velocity.x = lerpf(velocity.x, 0.0, 1.0 - exp(-ACCEL * delta))
		move_and_slide()
		update_animation()
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	# Vise toujours le joueur
	ancre.look_at(player.global_position)

	# Tir toutes les secondes
	if detect:
		timer -= delta
		if timer <= 0:
			if has_line_of_sight():
				shoot()
				timer = SHOOT_INTERVAL

	# Deplacement
	var target_vx := 0.0
	var dir := 0.0
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 5.0:
		dir = signf(dx)
		if cour:
			target_vx = dir * SPEED
		elif peur:
			target_vx = -dir * SPEED

	# Saut si bloque
	if (cour or peur) and is_on_floor() and is_on_wall() and dir != 0.0:
		velocity.y = JUMP_VELOCITY

	velocity.x = lerpf(velocity.x, target_vx, 1.0 - exp(-ACCEL * delta))

	move_and_slide()
	update_animation()


func shoot():
	$shoot.play("shoot")
	var bullet = bullet_scene.instantiate()
	get_parent().add_child(bullet)
	bullet.global_position = $ancre/flip/sniper/tip.global_position
	bullet.rotation = ancre.global_rotation
	bullet.direction = Vector2.RIGHT.rotated(ancre.global_rotation)
	bullet.shooter = self
	bullet.max_history = player.max_history()


func take_damage():
	set_alive(false)

func set_alive(value: bool):
	alive = value
	$ancre/flip/sniper.visible = value
	$CollisionShape2D.set_deferred("disabled", not value)
	if not value:
		$mouv.stop()
		$Sprite2D.frame = 8
		await get_tree().create_timer(5).timeout
		queue_free()
	


func update_animation() -> void:
	update_flip()
	
	if not alive:
		return
	
	var anim := "idle"
	if not is_on_floor():
		anim = "jump" if velocity.y < 0.0 else "fall"
	elif absf(velocity.x) > 10.0 and alive:
		anim = "walk"

	if anim_voulue != anim:
		anim_voulue = anim
		$mouv.play(anim)


# Flip selon le cote ou l'arme pointe
func update_flip() -> void:
	var vise_gauche := cos(ancre.rotation) < 0.0
	sprite.flip_h = vise_gauche
	flip.scale.y = -1 if vise_gauche else 1


func record_state():
	if history.size() >= player.max_history():
		history.pop_front()

	var mouv_anim := ""
	var mouv_pos := 0.0
	if $mouv.current_animation != "":
		mouv_anim = $mouv.current_animation
		mouv_pos = $mouv.current_animation_position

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
		"alive": alive,
		"cour": cour,
		"peur": peur,
		"anim": mouv_anim,
		"anim_pos": mouv_pos,
		"shoot_anim": shoot_anim,
		"shoot_pos": shoot_pos,
	})

func compute_rewind() -> void:
	if history.is_empty():
		return
	var s = history.pop_back()
	global_position = s.pos
	velocity = s.vel
	ancre.rotation = s.aim
	timer = s.timer
	cour = s.cour
	peur = s.peur
	set_alive(s.alive)
	update_flip()

	if s.anim != "":
		if $mouv.current_animation != s.anim:
			$mouv.play(s.anim)
		$mouv.pause()
		$mouv.seek(s.anim_pos, true)

	if s.shoot_anim != "":
		if $shoot.current_animation != s.shoot_anim:
			$shoot.play(s.shoot_anim)
		$shoot.pause()
		$shoot.seek(s.shoot_pos, true)
	else:
		$shoot.stop()

# Fin du rewind
func end_rewind() -> void:
	anim_voulue = ""
	if $shoot.current_animation != "" and $shoot.current_animation_position > 0.0:
		$shoot.play()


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

		# Autre chose
		return false

	return false
