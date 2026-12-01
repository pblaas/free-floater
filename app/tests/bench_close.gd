extends SceneTree

## Measure frame cost near a landmark vs. in an open plaza vs. high above.

const FRAMES := 120
const WARMUP := 30

var _city: Node
var _cam: Camera3D
var _phase := 0


func _init() -> void:
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	_city = scene.get_node("City")
	_cam = Camera3D.new()
	_cam.fov = 90.0
	_cam.far = 600.0
	root.add_child(_cam)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	await process_frame
	_run()


func _run() -> void:
	var spawn: Vector3 = _city.spawn_point
	var lm: Node3D = null
	for n in _city.get_node("Buildings").get_children():
		if n.is_in_group("landmarks"):
			lm = n
			break
	var base := lm.global_position if lm else Vector3.ZERO
	var shots := [
		{"name": "PLAZA", "pos": spawn + Vector3(8.0, 1.7, 8.0), "look": spawn + Vector3(12.0, 4.0, 12.0)},
		{"name": "NEAR_LANDMARK", "pos": base + Vector3(28.0, 1.7, 28.0), "look": base + Vector3(0.0, 30.0, 0.0)},
		{"name": "HIGH_OVER", "pos": Vector3(0.0, 180.0, 220.0), "look": Vector3(0.0, 10.0, 0.0)},
	]
	for s in shots:
		await _measure(s)
	print("draw_calls=%d primitives=%d" % [
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
	])
	quit(0)


func _measure(s: Dictionary) -> void:
	_cam.global_position = s["pos"]
	_cam.look_at(s["look"], Vector3.UP)
	_cam.make_current()
	for i in WARMUP:
		await process_frame
	var deltas := PackedFloat32Array()
	var prev := Time.get_ticks_usec()
	for i in FRAMES:
		await process_frame
		var now := Time.get_ticks_usec()
		deltas.append(float(now - prev) * 1e-6)
		prev = now
	deltas = deltas.slice(8)
	deltas.sort()
	var n := deltas.size()
	var avg := 0.0
	for d in deltas:
		avg += d
	avg /= n
	print("%-14s p50 %.2f avg %.2f p99 %.2f max %.2f ms" % [
		s["name"], deltas[n/2] * 1000.0, avg * 1000.0, deltas[int(n * 0.99)] * 1000.0, deltas[n-1] * 1000.0])
