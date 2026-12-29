extends Node3D

#region Exports
@export var grid_width: int = 20
@export var grid_depth: int = 15
@export var cell_size: float = 12.0
@export var road_scene: PackedScene
@export var player: CharacterBody3D
@export var van: VehicleBody3D
@export var house_scene: PackedScene
@export var sidewalk_scene: PackedScene
@export var sidewalk_width: float = 2.0
@onready var offset: float = cell_size / 2.0 + sidewalk_width / 2.0

#endregion

@onready var roads = $Roads
@onready var houses = $Houses
@onready var sidewalks = $Sidewalks
@onready var delivery_marker: MeshInstance3D = $DeliveryMarker
@onready var ground: StaticBody3D = $Ground

var map_random = true

var world_footprint: Rect2

var spawn_location: Vector3

var delivery_target: Node3D

#region array_vars
var grid: Array = []
var road_positions: Array[Vector3] = []
var house_candidates: Array[Dictionary] = []
var road_footprints: Array[Rect2] = []
var house_footprints: Array[Rect2] = []
var sidewalk_footprints: Array[Rect2] = []
var spawned_houses: Array[Node3D] = []


#endregion

func initialize_grid():
	for i in range(grid_depth):
		var row = []
		for j in range(grid_width):
			row.append(0)
		grid.append(row)
		
func generate_roads() -> void:
	var left: int = 2
	var right: int = grid_width - 3
	var top: int = 2
	var bottom: int = grid_depth - 3
	create_roads(Vector2i(left, top), Vector2i(right, top))
	create_roads(Vector2i(left, bottom), Vector2i(right, bottom))
	create_roads(Vector2i(left, top), Vector2i(left, bottom))
	create_roads(Vector2i(right, top), Vector2i(right, bottom))
	subdivide_block(left, right, top, bottom)

func create_roads(start: Vector2i, end: Vector2i):
	
	if start.y == end.y:
		for i in range(mini(start.x, end.x), maxi(start.x, end.x) + 1):
			grid[start.y][i] = 1
	elif start.x == end.x:
		for i in range(mini(start.y, end.y), maxi(start.y, end.y) + 1):
			grid[i][start.x] = 1

func subdivide_block(left: int, right: int, top: int, bottom: int):
	var width: int = right - left
	var depth: int = bottom - top
	var can_split_vertically: bool = width >= 8
	var can_split_horizontally: bool = depth >= 8

	if not can_split_horizontally and not can_split_vertically:
		return

	var split_vertically: bool

	if can_split_horizontally and can_split_vertically:
		split_vertically = randf() < 0.5
	elif can_split_horizontally and not can_split_vertically:
		split_vertically = false
	else:
		split_vertically = true

	if split_vertically:
		var chosen_vertical: int = randi_range(left + 4, right - 4)
		create_roads(Vector2i(chosen_vertical, top), Vector2i(chosen_vertical, bottom))
		subdivide_block(left, chosen_vertical, top, bottom)
		subdivide_block(chosen_vertical, right, top, bottom)
	else:
		var chosen_horizontal: int = randi_range(top + 4, bottom - 4)
		create_roads(Vector2i(left, chosen_horizontal), Vector2i(right, chosen_horizontal))
		subdivide_block(left, right, chosen_horizontal, bottom)
		subdivide_block(left, right, top, chosen_horizontal)


func spawn_roads():
	for i in range(grid_depth):
		for j in range(grid_width):
			if grid[i][j] == 1:
				var road_tile = road_scene.instantiate()
				roads.add_child(road_tile)
				road_tile.position = Vector3(j * cell_size, -0.1, i * cell_size)
				road_footprints.append(Rect2((j * cell_size) - (cell_size/2),(i * cell_size) - (cell_size/2), cell_size, cell_size))
				road_positions.append(road_tile.global_position)

func get_house_rotation(direction: String) -> float:
	match direction:
		"above":
			return 180.0
		"below":
			return 0.0
		"left":
			return -90.0
		"right":
			return 90.0
		_:
			return 0.0

func get_house_origin(cell: Vector2i, direction: String) -> Vector3:
	var house_position = Vector3(cell.x * cell_size, 0, cell.y * cell_size)
	var house_offset: float = cell_size / 2.0 - sidewalk_width

	match direction:
		"above":
			house_position += Vector3(0, 0, -house_offset)
		"below":
			house_position += Vector3(0, 0, house_offset)
		"left":
			house_position += Vector3(-house_offset, 0, 0)
		"right":
			house_position += Vector3(house_offset, 0, 0)

	return house_position

func get_house_footprint(origin: Vector3, direction: String, plot_count: int) -> Rect2:
	var width = plot_count * cell_size
	var depth = 16.0
	match direction:
		"below":
			var start_x = origin.x - width / 2
			var start_z = origin.z - depth
			return Rect2(start_x, start_z, width, depth)
		"above":
			var start_x = origin.x - width / 2
			return Rect2(start_x, origin.z, width, depth)
		"left":
			var start_z = origin.z - width / 2
			return Rect2(origin.x, start_z, depth, width)
		"right":
			var start_x = origin.x - depth
			var start_z = origin.z - width / 2
			return Rect2(start_x, start_z, depth, width)
		_:
			return Rect2()

func spawn_player():
	if road_positions.is_empty() != true:
		spawn_location = road_positions.pick_random()
		player.global_position = spawn_location + Vector3(0, 2, 0)
		van.global_position = spawn_location + Vector3(3, 3, 3)
		van.spawn_location = van.global_position
		player.spawn_location = player.global_position

func find_house_candidates():
	house_candidates.clear()
	for i in range(grid_depth):
		for j in range(grid_width):
			if grid[i][j] == 0:
				var directions: Array[String] = []
				
				if i > 0 and grid[i-1][j] == 1:
					directions.append("above")
				if i < (grid_depth - 1) and grid[i+1][j] == 1:
					directions.append("below")
				if j > 0 and grid[i][j-1] == 1:
					directions.append("left")
				if j < (grid_width - 1) and grid[i][j+1] == 1:
					directions.append("right")
				if not directions.is_empty():
					house_candidates.append({
						"cell": Vector2i(j, i),
						"directions": directions
					})

func overlaps_road(footprint: Rect2) -> bool:
	for i in road_footprints:
		if footprint.intersects(i):
			return true
	return false

func overlaps_house(footprint: Rect2) -> bool:
	for i in house_footprints:
		if footprint.intersects(i):
			return true
	return false

func calculate_world_footprint() -> void:
	world_footprint = Rect2(-cell_size / 2, -cell_size / 2, grid_width * cell_size, grid_depth * cell_size)

func is_inside_world(footprint: Rect2) -> bool:
	return world_footprint.encloses(footprint)

func spawn_sidewalks():
	for i in range(grid_depth):
		for j in range(grid_width):
			if grid[i][j] == 1:
				var directions: Array[String] = []
				
				if i > 0 and grid[i-1][j] == 0:
					directions.append("above")
				if i < (grid_depth - 1) and grid[i+1][j] == 0:
					directions.append("below")
				if j > 0 and grid[i][j-1] == 0:
					directions.append("left")
				if j < (grid_width - 1) and grid[i][j+1] == 0:
					directions.append("right")
				for direction in directions:
					var sidewalk = sidewalk_scene.instantiate()
					sidewalks.add_child(sidewalk)
					sidewalk.position = Vector3(j * cell_size, 0, i * cell_size)
					
					match direction:
						"above":
							sidewalk.position.z -= offset
						"below":
							sidewalk.position.z += offset
						"right":
							sidewalk.position.x += offset
							sidewalk.rotation_degrees.y = 90.0
						"left":
							sidewalk.position.x -= offset
							sidewalk.rotation_degrees.y = 90.0	

					sidewalk_footprints.append(get_sidewalk_footprint(sidewalk.position, direction))

func spawn_houses():
	for candidate in house_candidates:
		var cell: Vector2i = candidate["cell"]
		var directions: Array = candidate["directions"]
		for direction in directions:
			var origin = get_house_origin(cell, direction)
			var footprint = get_house_footprint(origin, direction, 1)
			if not overlaps_road(footprint) and not overlaps_house(footprint) and is_inside_world(footprint) and not overlaps_sidewalk(footprint):
				var house = house_scene.instantiate()
				houses.add_child(house)
				house.position = origin
				house.rotation_degrees.y = get_house_rotation(direction)
				house_footprints.append(footprint)
				spawned_houses.append(house)
				var zone = house.get_node("Visuals/DeliveryZone")
				zone.delivery_completed.connect(select_delivery_target)
				break

func generate_ground():
	var center = world_footprint.get_center()
	ground.position = Vector3(center.x, -0.6, center.y)
	var ground_size = Vector3(grid_width * cell_size, 1.0, grid_depth * cell_size)
	ground.get_node("MeshInstance3D").mesh.size = ground_size
	ground.get_node("CollisionShape3D").shape.size = ground_size

func select_delivery_target():
	if not spawned_houses.is_empty():
		delivery_target = spawned_houses.pick_random()
		delivery_target.get_node("Visuals/DeliveryZone").change_state(true)
		delivery_marker.global_position = delivery_target.global_position + Vector3(0, 6, 0)

func get_sidewalk_footprint(origin: Vector3, direction: String) -> Rect2:
	match direction:
		"above", "below":
			var start_x = origin.x - cell_size / 2
			var start_z = origin.z - sidewalk_width / 2
			return Rect2(start_x, start_z, cell_size, sidewalk_width)

		"left", "right":
			var start_x = origin.x - sidewalk_width / 2
			var start_z = origin.z - cell_size / 2
			return Rect2(start_x, start_z, sidewalk_width, cell_size)
		
		_:
			return Rect2()

func overlaps_sidewalk(footprint: Rect2) -> bool:
	for i in sidewalk_footprints:
		if i.intersects(footprint):
			return true
	return false

func _ready() -> void:
	initialize_grid()
	calculate_world_footprint()
	generate_ground()
	generate_roads()
	find_house_candidates()
	spawn_roads()
	spawn_sidewalks()
	spawn_houses()
	select_delivery_target()
	spawn_player()

