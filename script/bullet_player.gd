extends Node2D

const SPEED = 1200.0
const LIFETIME = .8

var direction = Vector2.RIGHT
var shooter: CollisionObject2D   
var max_history = 180

var life = LIFETIME
var alive = true
var rewinding = false
var history: Array = []

var hit = false


func _ready():
	add_to_group("bullets")


func _physics_process(delta):
	if rewinding:
		compute_rewind()
		return

	# Enregistre l'état de la balle à chaque frame
	history.append({"pos": global_position, "alive": alive, "life": life})
	if history.size() > max_history:
		history.pop_front()

	if alive:
		var from = global_position
		var to = from + direction * SPEED * delta

		var query = PhysicsRayQueryParameters2D.create(from, to)
		if shooter:
			query.exclude = [shooter.get_rid()]

		if hit:
			pass
		else:
			global_position = to
			life -= delta
			if life <= 0:
				die()
	elif not history[0].alive:
		queue_free()


func compute_rewind():
	if history.is_empty():
		
		queue_free()
		return
	var s = history.pop_back()
	global_position = s.pos
	alive = s.alive
	life = s.life
	visible = alive


func set_rewinding(value: bool):
	rewinding = value


func die():
	alive = false
	visible = false


func _on_detect_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemie") and alive:
		hit = true
		body.take_damage()
	if !body.is_in_group("player") and !body.is_in_group("way"):
		die()
	
