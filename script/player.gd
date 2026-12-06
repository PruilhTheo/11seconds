extends CharacterBody2D

# ---------- Mouvement ----------
const SPEED = 500.0
const JUMP_VELOCITY = -800.0
const GRAVITY = 1000.0
const SHORT_HOP_GRAVITY = 4000.0
const FALL_GRAVITY = 2500.0
const ACCEL = 4000.0
const FRICTION = 4000.0

# ---------- Dash ----------
const DASH_SPEED = 1500.0
const DASH_DURATION = 0.15
const DASH_DECEL = 2500.0
const DASH_RECHARGE_TIME = 3.0
var peutDash = true

var dash_recharge = 0.0
var dash_timer = 0.0
var dash_direction = Vector2.ZERO

# ---------- Attaque ----------
const ATTACK_ACTIVE = 0.15
const ATTACK_COOLDOWN = 0.3 

var attack_timer = 0.0
var attack_cooldown = 0.0

# ---------- Tir ----------
@export var bullet_scene: PackedScene
const TIR_COOLDOWN = 0.1
const MAX_BULLETS = 6

var tir_cooldown = 0.0
var bullets = MAX_BULLETS

# ---------- Rewind ----------
var replay_duration: float = 11.0
var rewinding: bool = false
var history: Array = []

@onready var attack_area = $Attack
@onready var attack_shape = $Attack/CollisionShape2D
@onready var attack_slash = $Attack/slash


func _ready():
	attack_shape.disabled = true
	attack_slash.visible = false
	if not attack_area.body_entered.is_connected(_on_attack_body_entered):
		attack_area.body_entered.connect(_on_attack_body_entered)


func _physics_process(delta):
	# Les données pour remonté le temp
	if Input.is_action_just_pressed("rewind") and not rewinding and not history.is_empty():
		rewind()

	if rewinding:
		compute_rewind(delta)
		return

	record_state()
	
	# Recharger le dash
	if is_on_floor():
		peutDash = true
	
	# Dash en cours
	if dash_timer > 0:
		dash_timer -= delta
		velocity = dash_direction * DASH_SPEED
	else:
		# Lancer un dash
		if Input.is_action_just_pressed("dash") and peutDash == true and is_on_floor() == false:
			peutDash = false
			dash_timer = DASH_DURATION
			dash_direction = (get_global_mouse_position() - global_position).normalized()
			velocity = dash_direction * DASH_SPEED
		else:
			# Gravité
			if not is_on_floor():
				velocity.y += get_gravity_value() * delta

			# Saut
			if Input.is_action_just_pressed("ui_accept") and is_on_floor():
				velocity.y = JUMP_VELOCITY

			# Déplacement horizontal
			var direction = Input.get_axis("gauche", "droite")
			if abs(velocity.x) > SPEED:
				velocity.x = move_toward(velocity.x, direction * SPEED, DASH_DECEL * delta)
			elif direction != 0:
				velocity.x = move_toward(velocity.x, direction * SPEED, ACCEL * delta)
			else:
				velocity.x = move_toward(velocity.x, 0, FRICTION * delta)

	update_attack(delta)
	move_and_slide()
	

# Retourne la bonne gravité
func get_gravity_value() -> float:
	if velocity.y < 0:
		if Input.is_action_pressed("ui_accept"):
			return GRAVITY
		return SHORT_HOP_GRAVITY
	return FALL_GRAVITY


func update_attack(delta):
	attack_cooldown = max(attack_cooldown - delta, 0.0)
	tir_cooldown = max(tir_cooldown - delta, 0.0)

	if attack_timer > 0:
		# Corps a corps
		attack_timer -= delta
		if attack_timer <= 0:
			attack_shape.set_deferred("disabled", true)
			attack_slash.visible = false
	else:
		# L'arme suit la souris tant qu'on n'attaque pas
		attack_area.look_at(get_global_mouse_position())

		if Input.is_action_just_pressed("m1"):
			if bullets > 0:
				if tir_cooldown <= 0:
					shoot()
			elif attack_cooldown <= 0:
				start_melee()

# Tirer
func shoot():
	var bullet = bullet_scene.instantiate()
	get_parent().add_child(bullet)
	bullet.global_position = $Attack/fleche.global_position
	bullet.rotation = attack_area.global_rotation
	bullet.direction = Vector2.RIGHT.rotated(attack_area.global_rotation)
	bullet.shooter = self
	bullet.max_history = max_history()
	bullets -= 1
	tir_cooldown = TIR_COOLDOWN

# Taper
func start_melee():
	attack_timer = ATTACK_ACTIVE
	attack_cooldown = ATTACK_COOLDOWN
	attack_shape.set_deferred("disabled", false)
	attack_slash.visible = true

# Recharge
func _on_attack_body_entered(body):
	if body.is_in_group("enemie"):
		bullets = MAX_BULLETS


# Nombre de frames gardées pour le rewind
func max_history() -> int:
	return int(replay_duration * Engine.physics_ticks_per_second)

# Enregistre l'état du joueur à chaque frame
func record_state():
	if history.size() >= max_history():
		history.pop_front()
	history.append({
		"pos": global_position,
		"aim": $Attack.rotation,
		"vel": velocity,
		"bullets": bullets,
		"slash": attack_slash.visible,
		"attack_timer": attack_timer,
		"attack_cooldown": attack_cooldown,
		"tir_cooldown": tir_cooldown,
		"dash_timer": dash_timer,
		"peut_dash": peutDash,
	})

# Remonte dans le temp
func compute_rewind(delta: float) -> void:
	var s = history.pop_back()
	global_position = s.pos
	$Attack.rotation = s.aim
	attack_slash.visible = s.slash
	bullets = s.bullets
	
	if history.is_empty():
		velocity = s.vel
		attack_timer = s.attack_timer
		attack_cooldown = s.attack_cooldown
		tir_cooldown = s.tir_cooldown
		dash_timer = s.dash_timer
		peutDash = s.peut_dash
		attack_shape.set_deferred("disabled", attack_timer <= 0)
		$CollisionShape2D.set_deferred("disabled", false)
		rewinding = false
		get_tree().call_group("bullets", "set_rewinding", false)
	
# Applique le remonte dans le temp
func rewind() -> void:
	rewinding = true
	$CollisionShape2D.set_deferred("disabled", true)
	attack_shape.set_deferred("disabled", true)
	get_tree().call_group("bullets", "set_rewinding", true)
