extends Area3D

signal delivery_completed

@export var reward: int = 50

var is_active: bool = false

func change_state(new_state: bool) -> void:
	is_active = new_state
	visible = new_state
	

func _physics_process(_delta: float) -> void:
	if not is_active:
		visible = false
		return

	var bodies = get_overlapping_bodies()
	for body in bodies:
		if body is RigidBody3D and body.is_in_group("Parcel") and body.freeze != true:
			print("Received Parcel!")
			Economy.add_money(reward)
			print("Balance: ", Economy.money)
			change_state(false)
			body.queue_free()
			delivery_completed.emit()
			return

