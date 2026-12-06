extends Node2D

const SPEED = 1200.0
const LIFETIME = 11.0

var direction = Vector2.RIGHT
var shooter: CollisionObject2D   
var max_history = 180

var life = LIFETIME
var alive = true
var rewinding = false
var history: Array = []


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
		var hit = get_world_2d().direct_space_state.intersect_ray(query)

		if hit:
			global_position = hit.position
			var body = hit.collider
			if body.is_in_group("enemie") and body.has_method("take_damage"):
				body.take_damage(1)
			die()
		else:
			global_position = to
			life -= delta
			if life <= 0:
				die()
	elif not history[0].alive:
		# Morte depuis plus longtemps que la durée du rewind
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
