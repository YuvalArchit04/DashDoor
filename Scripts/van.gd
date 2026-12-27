extends VehicleBody3D

@export var acceleration_force: float = 150.0
@export var max_steering: float = 0.4
@export var brake_force: float = 5.0
@export var speed_limit: float = 40.0

@onready var speedometer: Label = $CanvasLayer/Label


func _physics_process(delta: float) -> void:
	var speed = linear_velocity.length() * 3.6
	var throttle = Input.get_axis("reverse", "accelerate")
	var power_multiplier = clampf((speed_limit - speed) / 1.001, 0.0, 1.0)

	if speed > speed_limit:
		engine_force = 0
	else:
		engine_force = throttle * acceleration_force * power_multiplier
	
	var turn = Input.get_axis("steer_right", "steer_left")
	steering = turn * max_steering
	if Input.is_action_pressed("brake"):
		brake = brake_force
	else:
		brake = 0
	
	speedometer.text = "Speed: " + str(int(speed)) + " km/h"