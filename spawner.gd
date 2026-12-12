extends Node2D

@export var slasher: PackedScene
@export var gunner: PackedScene
@export var sniper: PackedScene

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		$Area2D.set_deferred("monitoring", false)
		for enfant in get_children():
			if enfant is Node2D and enfant.name.begins_with("sslash"):
				var instance = slasher.instantiate()
				add_child(instance)
				instance.global_position = enfant.global_position
			if enfant is Node2D and enfant.name.begins_with("sgunner"):
				var instance = gunner.instantiate()
				add_child(instance)
				instance.global_position = enfant.global_position
