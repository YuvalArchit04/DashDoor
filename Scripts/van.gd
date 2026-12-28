extends VehicleBody3D

@export var acceleration_force: float = 1600.0
@export var reverse_acceleration_force: float = 800.0
@export var min_steering: float = 0.14
@export var max_steering: float = 0.65
@export var brake_force: float = 17.0
@export var speed_limit: float = 40.0
@export var reverse_speed_limit: float = 20.0
@export var force_change_rate: float = 1500.0
@export var speed_gain: float = 150.0
@export var steering_change_rate: float = 2.5
@export var cornering_force_multiplier: float = 1.3

@onready var speedometer: Label = $CanvasLayer/Label
@onready var van_cam: Camera3D = $VanCam

var is_driving: bool = false

func enter_vehicle():
	is_driving = true
	van_cam.current = true

func exit_vehicle():
	is_driving = false
	van_cam.current = false

func _physics_process(delta: float) -> void:
	if is_driving:
		var speed = linear_velocity.length() * 3.6
		var forward_speed = linear_velocity.dot(global_transform.basis.z.normalized()) * 3.6
		var throttle = Input.get_axis("reverse", "accelerate")
		var target_speed: float
	
		if throttle < 0:
			target_speed = -reverse_speed_limit
		elif throttle == 0:
			target_speed = 0.0
		else:
			target_speed = speed_limit

		var speed_error = target_speed - forward_speed
		var target_force = clampf(speed_error * speed_gain, -reverse_acceleration_force, acceleration_force)

		if throttle == 0:
			target_force = 0.0

		engine_force = move_toward(engine_force, target_force, force_change_rate * delta)
	
		var turn = Input.get_axis("steer_right", "steer_left")
		var current_steering = lerpf(max_steering, min_steering, pow(clampf(speed / speed_limit, 0, 1), 2))
		var target_steering = turn * current_steering
		steering = move_toward(steering, target_steering, steering_change_rate * delta)

		if Input.is_action_pressed("brake"):
			brake = brake_force
		else:
			brake = 0

		speedometer.visible = true
		speedometer.text = "Speed: " + str(int(speed)) + " km/h"

	else:
		engine_force = 0
		steering = move_toward(steering, 0.0, steering_change_rate * delta)
		brake = brake_force
		speedometer.visible = false