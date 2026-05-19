class_name HitEffect
extends Node3D

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D

func play() -> void:
	scale = Vector3.ONE * 0.6
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 1.6, 0.18)
	tween.parallel().tween_property(mesh_instance, "transparency", 1.0, 0.18)
	await tween.finished
	queue_free()
