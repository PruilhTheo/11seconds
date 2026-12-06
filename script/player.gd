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

# ---------- Attaque ----------
const ATTACK_ACTIVE = 0.15
const ATTACK_COOLDOWN = 0.3 

var dash_recharge = 0.0
var dash_timer = 0.0
var dash_direction = Vector2.ZERO

var attack_timer = 0.0
var attack_cooldown = 0.0

@onready var attack_area = $Attack
@onready var attack_shape = $Attack/CollisionShape2D
@onready var attack_slash = $Attack/slash


func _ready():
	attack_shape.disabled = true
	attack_slash.visible = false


func _physics_process(delta):
	# Recharger le dash
	if is_on_floor():
		peutDash = true
	

	# Dash en cours
	if dash_timer > 0:
		dash_timer -= delta
		velocity = dash_direction * DASH_SPEED
	else:
		# Lancer un dash
		if Input.is_action_just_pressed("dash") and peutDash == true:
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

	if attack_timer > 0:
		attack_timer -= delta
		if attack_timer <= 0:
			attack_shape.set_deferred("disabled", true)
			attack_slash.visible = false
	else:
		# L'arme suit la souris tant qu'on n'attaque pas
		attack_area.look_at(get_global_mouse_position())
		if Input.is_action_just_pressed("m1") and attack_cooldown <= 0:
			attack_timer = ATTACK_ACTIVE
			attack_cooldown = ATTACK_COOLDOWN
			attack_shape.set_deferred("disabled", false)
			attack_slash.visible = true
