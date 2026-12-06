extends Camera2D

@export var target: Node2D  
@export var follow_speed: float = 10.0      
@export var drag_amount: float = 0.10      
@export var drag_smoothing: float = 8.0    

var drag_offset: Vector2 = Vector2.ZERO
var last_target_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	position_smoothing_enabled = false
	if target:
		global_position = target.global_position
		last_target_pos = target.global_position

func _process(delta: float) -> void:
	if not target:
		return

	# Vitesse du perso 
	var target_velocity = (target.global_position - last_target_pos) / delta if delta > 0 else Vector2.ZERO
	last_target_pos = target.global_position

	# Le drag de la cam
	var desired_drag = target_velocity * drag_amount
	drag_offset = drag_offset.lerp(desired_drag, drag_smoothing * delta)

	# Position de la ou veuxaller la cam
	var target_pos = target.global_position + drag_offset

	# Truc pour que ce soit clean
	global_position = global_position.lerp(target_pos, follow_speed * delta)
