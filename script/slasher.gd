extends CharacterBody2D

const SPEED = 450.0
const ACCEL = 5.0
const JUMP_VELOCITY = -600.0
const WINDUP_TIME = 0.3
const COOLDOWN_TIME = 1.0

var cour = false
var attack = false
var winding = false
var alive = true
var windup_timer = 0.0
var cooldown = 0.0

var player: CharacterBody2D = null
var history: Array = []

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

	# Coup au corps à corps
	cooldown = maxf(cooldown - delta, 0.0)

	if winding:
		if not attack:
			winding = false
		else:
			windup_timer -= delta
			if windup_timer <= 0.0:
				hit()
				winding = false
				cooldown = COOLDOWN_TIME
	elif attack and cooldown <= 0.0:
		winding = true
		windup_timer = WINDUP_TIME

	# Déplacement
	var target_vx := 0.0
	var dir := 0.0
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 5.0:
		dir = signf(dx)
		if cour and not winding:
			target_vx = dir * SPEED

	# Saut si bloqué
	if cour and is_on_floor() and is_on_wall() and dir != 0.0 and !winding:
		velocity.y = JUMP_VELOCITY

	velocity.x = lerpf(velocity.x, target_vx, 1.0 - exp(-ACCEL * delta))

	move_and_slide()


func hit():
	player.rewind()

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
		"alive": alive,
		"cour": cour,
		"winding": winding,
		"windup_timer": windup_timer,
		"cooldown": cooldown,
	})

func compute_rewind() -> void:
	if history.is_empty():
		return
	var s = history.pop_back()
	global_position = s.pos
	velocity = s.vel
	$ancre.rotation = s.aim
	cour = s.cour
	winding = s.winding
	windup_timer = s.windup_timer
	cooldown = s.cooldown
	set_alive(s.alive)


func _on_detect_body_entered(body: Node2D) -> void:
	if body == player:
		cour = true

func _on_detect_body_exited(body: Node2D) -> void:
	if body == player:
		cour = false


func _on_attack_body_entered(body: Node2D) -> void:
	if body == player:
		$slash.play("slash")
		attack = true

func _on_attack_body_exited(body: Node2D) -> void:
	if body == player:
		attack = false
