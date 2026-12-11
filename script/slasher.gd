extends CharacterBody2D

const SPEED = 300.0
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

var anim_voulue := ""
var was_rewinding := false

var player: CharacterBody2D = null
var history: Array = []

@onready var sprite: Sprite2D = $Sprite2D
@onready var ancre: Node2D = $ancre
@onready var flip: Node2D = $ancre/flip  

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

	# Première frame après le rewind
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

	# Coup au corps à corps
	cooldown = maxf(cooldown - delta, 0.0)

	if winding:
		if not attack:
			# Le joueur est sorti de la zone avant coup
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
		$slash.play("slash")

	# Déplacement
	var target_vx := 0.0
	var dir := 0.0
	var dx := player.global_position.x - global_position.x
	if absf(dx) > 5.0:
		dir = signf(dx)
		if cour and not winding:
			target_vx = dir * SPEED

	# Saut si bloqué
	if cour and is_on_floor() and is_on_wall() and dir != 0.0:
		velocity.y = JUMP_VELOCITY

	velocity.x = lerpf(velocity.x, target_vx, 1.0 - exp(-ACCEL * delta))

	move_and_slide()
	update_animation()


func hit():
	player.rewind()


func take_damage():
	set_alive(false)
	
func set_alive(value: bool):
	alive = value
	$ancre/flip/cut.visible = value
	$CollisionShape2D.set_deferred("disabled", not value)
	if not value:
		$mouv.stop()
		$Sprite2D.frame = 8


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


# Le sprite et l'arme se retournent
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

	var slash_anim := ""
	var slash_pos := 0.0
	if $slash.is_playing():
		slash_anim = $slash.current_animation
		slash_pos = $slash.current_animation_position

	history.append({
		"pos": global_position,
		"vel": velocity,
		"aim": ancre.rotation,
		"alive": alive,
		"cour": cour,
		"winding": winding,
		"windup_timer": windup_timer,
		"cooldown": cooldown,
		"anim": mouv_anim,
		"anim_pos": mouv_pos,
		"slash_anim": slash_anim,
		"slash_pos": slash_pos,
	})

func compute_rewind() -> void:
	if history.is_empty():
		return
	var s = history.pop_back()
	global_position = s.pos
	velocity = s.vel
	ancre.rotation = s.aim
	cour = s.cour
	winding = s.winding
	windup_timer = s.windup_timer
	cooldown = s.cooldown
	set_alive(s.alive)
	update_flip()

	if s.anim != "":
		if $mouv.current_animation != s.anim:
			$mouv.play(s.anim)
		$mouv.pause()
		$mouv.seek(s.anim_pos, true)

	if s.slash_anim != "":
		if $slash.current_animation != s.slash_anim:
			$slash.play(s.slash_anim)
		$slash.pause()
		$slash.seek(s.slash_pos, true)
	else:
		$slash.stop()

func end_rewind() -> void:
	anim_voulue = ""
	if winding and $slash.current_animation != "":
		$slash.play()


func _on_detect_body_entered(body: Node2D) -> void:
	if body == player:
		cour = true

func _on_detect_body_exited(body: Node2D) -> void:
	if body == player:
		cour = false


func _on_attack_body_entered(body: Node2D) -> void:
	if body == player:
		attack = true

func _on_attack_body_exited(body: Node2D) -> void:
	if body == player:
		attack = false
