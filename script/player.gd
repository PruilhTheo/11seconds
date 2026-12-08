extends CharacterBody2D

# ---------- Mouvement ----------
const SPEED = 500.0
const JUMP_VELOCITY = -800.0
const GRAVITY = 1500.0
const SHORT_HOP_GRAVITY = 4000.0
const FALL_GRAVITY = 2500.0
const ACCEL = 4000.0
const FRICTION = 4000.0

@onready var coyoteTimer = $CoyoteTimer

# ---------- Dash ----------
const DASH_SPEED = 1300.0
const DASH_DURATION = 0.10
const DASH_DECEL = 2500.0
const DASH_RECHARGE_TIME = 1.5
var peutDash = true

var dash_recharge = 0.0
var dash_timer = 0.0
var dash_direction = Vector2.ZERO
var facing = 1

# ---------- Tir ----------
@export var bullet_scene: PackedScene
const TIR_COOLDOWN = 0.2
const MAX_BULLETS = 6
const RELOAD_TIME = 1.5

var tir_cooldown = 0.0
var reload_timer = 0.0
var bullets = MAX_BULLETS

# ---------- Rewind ----------
const REWIND_TIME = 1.0
const MAX_REWINDS = 11

var rewinds_left = MAX_REWINDS
var rewind_frames_left = 0

var replay_duration: float = 11.0
var rewinding: bool = false
var history: Array = []


func _physics_process(delta):
	if rewinding:
		compute_rewind(delta)
		return

	record_state()
	
	# Recharger le dash
	if not peutDash:
		dash_recharge += delta
		if dash_recharge >= DASH_RECHARGE_TIME:
			dash_recharge = 0.0
			peutDash = true

	# Direction regardée (pour le dash)
	var input_dir = Input.get_axis("gauche", "droite")
	if input_dir != 0:
		facing = sign(input_dir)
	
	# Dash en cours
	if dash_timer > 0:
		dash_timer -= delta
		velocity = dash_direction * DASH_SPEED
	else:
		# Lancer un dash
		if Input.is_action_just_pressed("dash") and peutDash == true:
			peutDash = false
			dash_timer = DASH_DURATION
			dash_direction = Vector2(facing, 0)
			velocity = dash_direction * DASH_SPEED
			$mouv.play("dash")
		else:
			# Gravité
			if not is_on_floor():
				velocity.y += get_gravity_value() * delta

			# Saut
			if Input.is_action_just_pressed("ui_accept") and (is_on_floor() or not coyoteTimer.is_stopped()):
				velocity.y = JUMP_VELOCITY
				coyoteTimer.stop()

			# Déplacement horizontal
			var direction = Input.get_axis("gauche", "droite")
			if abs(velocity.x) > SPEED:
				velocity.x = move_toward(velocity.x, direction * SPEED, DASH_DECEL * delta)
			elif direction != 0:
				velocity.x = move_toward(velocity.x, direction * SPEED, ACCEL * delta)
			else:
				velocity.x = move_toward(velocity.x, 0, FRICTION * delta)

	update_attack(delta)
	var etait_au_sol := is_on_floor()
	move_and_slide()
	if etait_au_sol and not is_on_floor() and velocity.y >= 0.0:
		coyoteTimer.start()
	update_animation()
	

# Retourne la bonne gravité
func get_gravity_value() -> float:
	if velocity.y < 0:
		if Input.is_action_pressed("ui_accept"):
			return GRAVITY
		return SHORT_HOP_GRAVITY
	return FALL_GRAVITY


func update_attack(delta):
	tir_cooldown = max(tir_cooldown - delta, 0.0)

	# L'arme suit la souris
	$ancre.look_at(get_global_mouse_position())

	# Rechargement en cours
	if reload_timer > 0:
		reload_timer -= delta
		if reload_timer <= 0:
			print("fin reload")
			bullets = MAX_BULLETS
		return

	# Lancer un rechargement à la main
	if Input.is_action_just_pressed("reload") and bullets < MAX_BULLETS:
		reload_timer = RELOAD_TIME
		$reload.play("reload")
		print("reload")
		return

	if Input.is_action_just_pressed("m1") and bullets > 0 and tir_cooldown <= 0:
		shoot()

# Tirer
func shoot():
	tir_cooldown = TIR_COOLDOWN
	$reload.play("shoot")
	var bullet = bullet_scene.instantiate()
	get_parent().add_child(bullet)
	bullet.global_position = $ancre/flip/gun/tip.global_position
	bullet.rotation = $ancre.global_rotation
	bullet.direction = Vector2.RIGHT.rotated($ancre.global_rotation)
	bullet.shooter = self
	bullet.max_history = max_history()
	bullets -= 1


# Nombre de frames gardées pour le rewind
func max_history() -> int:
	return int(replay_duration * Engine.physics_ticks_per_second)

# Enregistre l'état du joueur à chaque frame
func record_state():
	if history.size() >= max_history():
		history.pop_front()

	var reload_anim := ""
	var reload_pos := 0.0
	if $reload.is_playing():
		reload_anim = $reload.current_animation
		reload_pos = $reload.current_animation_position

	var mouv_anim := ""
	var mouv_pos := 0.0
	if $mouv.current_animation != "":
		mouv_anim = $mouv.current_animation
		mouv_pos = $mouv.current_animation_position

	history.append({
		"pos": global_position,
		"aim": $ancre.rotation,
		"vel": velocity,
		"bullets": bullets,
		"reload_timer": reload_timer,
		"tir_cooldown": tir_cooldown,
		"dash_timer": dash_timer,
		"dash_recharge": dash_recharge,
		"peut_dash": peutDash,
		"anim": mouv_anim,
		"anim_pos": mouv_pos,
		"facing": facing,
		"reload_anim": reload_anim,
		"reload_anim_pos": reload_pos,
	})

# Remonte dans le temp
func compute_rewind(delta: float) -> void:
	var s = history.pop_back()
	global_position = s.pos
	$ancre.rotation = s.aim
	bullets = s.bullets
	
	facing = s.facing
	update_flip()

	if s.anim != "":
		if $mouv.current_animation != s.anim:
			$mouv.play(s.anim)
		$mouv.pause()
		$mouv.seek(s.anim_pos, true)
		
	if s.reload_anim != "":
		if $reload.current_animation != s.reload_anim:
			$reload.play(s.reload_anim)
		$reload.pause()
		$reload.seek(s.reload_anim_pos, true)
	else:
		$reload.stop()
		
	rewind_frames_left -= 1
	
	if history.is_empty() or rewind_frames_left <= 0:
		velocity = s.vel
		reload_timer = s.reload_timer
		tir_cooldown = s.tir_cooldown
		dash_timer = s.dash_timer
		dash_recharge = s.dash_recharge
		peutDash = s.peut_dash
		$CollisionShape2D.set_deferred("disabled", false)
		rewinding = false
		get_tree().call_group("bullets", "set_rewinding", false)
		$mouv.play()
		if $reload.current_animation != "":
			$reload.play()
	
# Applique le remonte dans le temp
func rewind() -> void:
	if rewinds_left > 0:
		rewinds_left -= 1
		rewind_frames_left = int(REWIND_TIME * Engine.physics_ticks_per_second)
		rewinding = true
		$CollisionShape2D.set_deferred("disabled", true)
		get_tree().call_group("bullets", "set_rewinding", true)
	else :
		print("mort")


func update_animation() -> void:
	update_flip()
	
	# Le dash prio
	if $mouv.current_animation == "dash" and $mouv.is_playing():
		return

	var anim := "idle"

	if not is_on_floor():
		anim = "fall"
	elif absf(velocity.x) > 10.0:
		anim = "walk"

	if $mouv.current_animation != anim:
		$mouv.play(anim)

func update_flip() -> void:
	var vise_gauche := cos($ancre.rotation) < 0.0
	$Sprite2D.flip_h = vise_gauche
	$ancre/flip.scale.y = -1 if vise_gauche else 1
