extends SceneTree

# A/B/A/B of Sky.process_mode in night mode (city view) — is the radiance
# map bake showing up as a per-frame or per-N-frame cost?

const FLIGHT_SECONDS := 4.0

var _city: CityBuilder
var _cam: Camera3D
var _t := 0.0
var _phase := 0
var _deltas := PackedFloat32Array()
var _results := {}
var _modes := [
	Sky.PROCESS_MODE_QUALITY,
	Sky.PROCESS_MODE_REALTIME,
	Sky.PROCESS_MODE_QUALITY,
	Sky.PROCESS_MODE_REALTIME,
]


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
	_city.set_mode(CityBuilder.Mode.NIGHT)
	_run_phase()


func _run_phase() -> void:
	_deltas.clear()
	_t = 0.0
	_phase += 1
	if _phase > _modes.size():
		for k in _results:
			var r: Dictionary = _results[k]
			print("%-12s p50 %5.2f  avg %5.2f  p99 %5.2f  max %5.2f  <45:%3d" % [
				k, r["p50"], r["avg"], r["p99"], r["max"], r["st45"]])
		quit(0)
		return
	var sky := _city.get_node("WorldEnv").environment.sky as Sky
	sky.process_mode = _modes[_phase - 1]
	print("phase ", _phase, " process_mode=", sky.process_mode)
	await _flight()
	_results["PHASE%d_%s" % [_phase, "Q" if _modes[_phase - 1] == Sky.PROCESS_MODE_QUALITY else "RT"]] = _summary()
	await _run_phase()


func _flight() -> void:
	var half := 6.0 * CityBuilder.SPACING
	var prev := Time.get_ticks_usec()
	while _t < FLIGHT_SECONDS:
		await process_frame
		var now := Time.get_ticks_usec()
		var d := float(now - prev) * 1e-6
		prev = now
		_t += d
		_deltas.append(d)
		_cam.global_position = Vector3(
			sin(_t * 0.5) * half, 38.0, cos(_t * 0.5) * half)
		var f := Vector3(-sin(_t * 0.5), -0.05, -cos(_t * 0.5))
		_cam.look_at(_cam.global_position + f, Vector3.UP)


func _summary() -> Dictionary:
	var ds := _deltas.slice(8)
	var total := 0.0
	var st := 0
	var sorted := ds.duplicate()
	sorted.sort()
	for d in ds:
		total += d
		if d > 1.0 / 45.0:
			st += 1
	var n := float(maxi(ds.size(), 1))
	return {
		"p50": sorted[int(n * 0.5)] * 1000.0,
		"avg": total / n * 1000.0,
		"p99": sorted[int(n * 0.99)] * 1000.0,
		"max": sorted[sorted.size() - 1] * 1000.0,
		"st45": st,
	}
