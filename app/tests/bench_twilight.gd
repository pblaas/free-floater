extends SceneTree

# Day vs night vs twilight frame cost, with a glow-off twilight to isolate
# the bloom pass (only twilight turns glow on).

const FLIGHT_SECONDS := 5.0

var _city: CityBuilder
var _cam: Camera3D
var _t := 0.0
var _phase := 0
var _deltas := PackedFloat32Array()
var _results := {}
var _names := ["DAY", "NIGHT", "TWILIGHT", "TWILIGHT_NO_GLOW"]


func _init() -> void:
	var scene := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	_city = scene.get_node("City")
	_cam = Camera3D.new()
	_cam.fov = 90.0
	_cam.far = 400.0
	root.add_child(_cam)
	_cam.global_position = _city.spawn_point
	_cam.make_current()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await process_frame
	await process_frame
	_run_phase()


func _run_phase() -> void:
	_deltas.clear()
	_t = 0.0
	_phase += 1
	if _phase > _names.size():
		for k in _results:
			var r: Dictionary = _results[k]
			print("%-18s p50 %5.2f  avg %5.2f  p99 %5.2f  max %5.2f" % [
				k, r["p50"], r["avg"], r["p99"], r["max"]])
		quit(0)
		return
	var pname: String = _names[_phase - 1]
	match pname:
		"DAY":
			_city.set_mode(CityBuilder.Mode.DAY)
		"NIGHT":
			_city.set_mode(CityBuilder.Mode.NIGHT)
		_:
			_city.set_mode(CityBuilder.Mode.TWILIGHT)
	if pname == "TWILIGHT_NO_GLOW":
		_city.get_node("WorldEnv").environment.glow_enabled = false
	print("phase: ", pname)
	await _flight()
	_results[pname] = _summary()
	_city.get_node("WorldEnv").environment.glow_enabled = _phase == 3
	await _run_phase()


func _flight() -> void:
	var half := 7.0 * CityBuilder.SPACING
	var prev := Time.get_ticks_usec()
	while _t < FLIGHT_SECONDS:
		await process_frame
		var now := Time.get_ticks_usec()
		var d := float(now - prev) * 1e-6
		prev = now
		_t += d
		_deltas.append(d)
		_cam.global_position = Vector3(
			sin(_t * 0.5) * half, 40.0, cos(_t * 0.5) * half)
		var f := Vector3(-sin(_t * 0.5), 0.05, -cos(_t * 0.5))
		_cam.look_at(_cam.global_position + f, Vector3.UP)


func _summary() -> Dictionary:
	var ds := _deltas.slice(8)
	var total := 0.0
	var sorted := ds.duplicate()
	sorted.sort()
	for d in ds:
		total += d
	var n := float(maxi(ds.size(), 1))
	return {
		"p50": sorted[int(n * 0.5)] * 1000.0,
		"avg": total / n * 1000.0,
		"p99": sorted[int(n * 0.99)] * 1000.0,
		"max": sorted[sorted.size() - 1] * 1000.0,
	}
