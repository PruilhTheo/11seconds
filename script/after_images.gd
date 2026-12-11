extends Node2D

@export var caraSprite : Sprite2D
@export var frequency = 0.08
@export var imageDuration = 0.2
@export var duration = 0.3

@onready var timer = $Timer

func start():
	add_after_image()
	timer.wait_time = frequency
	timer.start()
	await get_tree().create_timer(duration).timeout
	stop()

func stop():
	timer.stop()

func _on_timer_timeout() -> void:
	add_after_image()

func add_after_image():
	var afterImage: Sprite2D = caraSprite.duplicate()
	afterImage.modulate.a = 0.90
	afterImage.material = null
	afterImage.top_level = true
	add_child(afterImage)
	afterImage.global_position = caraSprite.global_position

	# Fade puis sup
	var tween = create_tween()
	tween.tween_property(afterImage, "modulate:a", 0.0, imageDuration)
	tween.tween_callback(afterImage.queue_free)
