extends Area3D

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
			body.queue_free()

