extends CanvasLayer

@onready var money_label: Label = $Control/MoneyLabel
@onready var direction_arrow: TextureRect = $Control/DirectionArrow

@onready var map_generator = get_parent()

func _ready() -> void:
	money_label.text = "Money: $" + str(Economy.money)
	Economy.money_changed.connect(func():
		money_label.text = "Money: $" + str(Economy.money)
	)

func _physics_process(_delta: float) -> void:
	var active_cam = get_viewport().get_camera_3d()
	var active_target = map_generator.delivery_target

	if not is_instance_valid(active_target) or active_cam == null:
		return

	var local_target = active_cam.to_local(active_target.global_position)
	var angle = atan2(local_target.x, -local_target.z)
	direction_arrow.rotation = angle - PI / 2
