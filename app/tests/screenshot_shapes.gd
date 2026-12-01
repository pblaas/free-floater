extends Node

## Capture two angles of the 4x city so the new silhouettes (podium, L-plan,
## taper, round) and the taller landmark ring can be eyeballed.

const OUT_A := "user://captures/shapes_aerial.png"
const OUT_B := "user://captures/shapes_street.png"
const OUT_E := "user://captures/shapes_landmark_base.png"
const OUT_C := "user://captures/shapes_aerial_night.png"
const OUT_D := "user://captures/shapes_street_night.png"

var _scene: Node
var _cam: Camera3D
var _city: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://captures")
	_scene = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(_scene)
	_city = _scene.get_node("City")
	_cam = Camera3D.new()
	_cam.name = "ShotCam"
	_cam.far = 2000.0
	_cam.fov = 70.0
	add_child(_cam)
	_shoot(OUT_A, Vector3(0.0, 190.0, 260.0), Vector3(0.0, 20.0, 0.0))
	_run()


func _run() -> void:
	for i in 12:
		await get_tree().process_frame
	await _snap(OUT_A)
	var spawn: Vector3 = _city.spawn_point
	_shoot(OUT_B, spawn + Vector3(60.0, 35.0, 90.0), spawn + Vector3(-40.0, 10.0, -60.0))
	for i in 12:
		await get_tree().process_frame
	await _snap(OUT_B)
	var lm: Node3D = null
	for n in _city.get_node("Buildings").get_children():
		if n.is_in_group("landmarks"):
			lm = n
			break
	if lm != null:
		var base: Vector3 = lm.global_position
		_shoot(OUT_E, base + Vector3(30.0, 16.0, 30.0), base + Vector3(0.0, 22.0, 0.0))
		for i in 12:
			await get_tree().process_frame
		await _snap(OUT_E)
	_city.set_night(true)
	_shoot(OUT_C, Vector3(0.0, 190.0, 260.0), Vector3(0.0, 20.0, 0.0))
	for i in 30:
		await get_tree().process_frame
	await _snap(OUT_C)
	_shoot(OUT_D, spawn + Vector3(60.0, 35.0, 90.0), spawn + Vector3(-40.0, 10.0, -60.0))
	for i in 12:
		await get_tree().process_frame
	await _snap(OUT_D)
	get_tree().quit(0)


func _shoot(path: String, cam_pos: Vector3, look_at: Vector3) -> void:
	_cam.global_position = cam_pos
	_cam.look_at(look_at, Vector3.UP)
	_cam.make_current()
	print("shoot ", path, " at ", _cam.global_position)


func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var active := get_viewport().get_camera_3d()
	print("active cam ", active, " pos ", active.global_position if active else Vector3.ZERO)
	var img := get_viewport().get_texture().get_image()
	if img == null:
		print("capture failed for ", path)
		return
	img.save_png(path)
	print("saved ", ProjectSettings.globalize_path(path), " ", img.get_size(), " cam ", _cam.global_position)
