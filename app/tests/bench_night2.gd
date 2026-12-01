extends SceneTree

# Bisect bench: which night-only feature costs frames?
#   1-4  sky-heavy view (camera pitched up, sky fills most of the frame)
#        isolates the animated night_sky.gdshader (stars/galaxies/meteors)
#        vs. facade emission masks
#   5-6 city view (the real play orientation) for a reference delta
#   7    day->night toggles, to catch one-time mode-switch hitches
#        (shader/pipeline compilation, radiance re-bake)

const FLIGHT_SECONDS := 6.0
const ORBIT_W := 0.55

var _city: CityBuilder
var _cam: Camera3D
var _t := 0.0
var _pitch := 0.55
var _deltas := PackedFloat32Array()
var _phase := 0
var _results := {}
var _names := [
	"DAY_SKYVIEW",
	"NIGHT_SKYVIEW",
	"NIGHT_PLAIN_SKY",
	"NIGHT_NO_EMISSION",
	"DAY_CITYVIEW",
	"NIGHT_CITYVIEW",
	"SWITCH_HITCH",
	"NIGHT_CITY_PLAIN_SKY",
	"NIGHT_REALTIME_SKY",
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
	_run_phase()


func _run_phase() -> void:
	_deltas.clear()
	_t = 0.0
	_phase += 1
	if _phase > _names.size():
		_report()
		quit(0)
		return
	_setup(_phase)
	print("phase: ", _names[_phase - 1])
	await _flight()
	_results[_names[_phase - 1]] = _summarize()
	_teardown(_phase)
	await _run_phase()


func _setup(p: int) -> void:
	var pname: String = _names[p - 1]
	_pitch = 0.62 if pname.ends_with("SKYVIEW") or pname in ["NIGHT_PLAIN_SKY", "NIGHT_NO_EMISSION"] else -0.05
	if pname.begins_with("DAY") or pname == "SWITCH_HITCH":
		_city.set_mode(CityBuilder.Mode.DAY)
	else:
		_city.set_mode(CityBuilder.Mode.NIGHT)
	if pname in ["NIGHT_PLAIN_SKY", "NIGHT_CITY_PLAIN_SKY"]:
		(_city.get_node("WorldEnv").environment.sky).sky_material = _city._sky_mat
	elif pname == "NIGHT_NO_EMISSION":
		for entry in _city._facade_mats:
			(entry["mat"] as StandardMaterial3D).emission_enabled = false
	elif pname == "NIGHT_REALTIME_SKY":
		(_city.get_node("WorldEnv").environment.sky).process_mode = Sky.PROCESS_MODE_REALTIME


func _teardown(p: int) -> void:
	var pname: String = _names[p - 1]
	if pname in ["NIGHT_PLAIN_SKY", "NIGHT_CITY_PLAIN_SKY"]:
		(_city.get_node("WorldEnv").environment.sky).sky_material = _city._night_sky_mat
	elif pname == "NIGHT_NO_EMISSION":
		for entry in _city._facade_mats:
			_city._apply_facade_mode(entry["mat"] as StandardMaterial3D, entry["rec"] as Dictionary)
	elif pname == "NIGHT_REALTIME_SKY":
		(_city.get_node("WorldEnv").environment.sky).process_mode = Sky.PROCESS_MODE_QUALITY


func _flight() -> void:
	var half := 8.0 * CityBuilder.SPACING
	var prev_us := Time.get_ticks_usec()
	if _names[_phase - 1] == "SWITCH_HITCH":
		# Toggle the switch repeatedly instead of flying; every frame during a
		# switch is a frame the player sees hitch.
		for i in 6:
			_city.set_mode(CityBuilder.Mode.NIGHT if i % 2 == 0 else CityBuilder.Mode.DAY)
			for f in 20:
				await process_frame
				var now := Time.get_ticks_usec()
				var delta := float(now - prev_us) * 1e-6
				prev_us = now
				_deltas.append(delta)
		return
	while _t < FLIGHT_SECONDS:
		await process_frame
		var now := Time.get_ticks_usec()
		var delta := float(now - prev_us) * 1e-6
		prev_us = now
		_t += delta
		_deltas.append(delta)
		_cam.global_position = Vector3(
			sin(_t * ORBIT_W) * half,
			40.0 + 8.0 * sin(_t * ORBIT_W * 2.0),
			cos(_t * ORBIT_W) * half)
		var forward := Vector3(
			-sin(_t * ORBIT_W) * cos(_pitch),
			-sin(_pitch),
			-cos(_t * ORBIT_W) * cos(_pitch))
		_cam.look_at(_cam.global_position + forward, Vector3.UP)


func _summarize() -> Dictionary:
	var ds := _deltas.slice(8)
	var total := 0.0
	var stutters := 0
	var hitches := 0
	var sorted := ds.duplicate()
	sorted.sort()
	for d in ds:
		total += d
		if d > 1.0 / 45.0:
			stutters += 1
		if d > 1.0 / 30.0:
			hitches += 1
	var n := float(maxi(ds.size(), 1))
	return {
		"avg_ms": total / n * 1000.0,
		"p50_ms": sorted[int(n * 0.5)] * 1000.0,
		"p99_ms": sorted[int(n * 0.99)] * 1000.0,
		"max_ms": sorted[sorted.size() - 1] * 1000.0,
		"below_45fps": stutters,
		"below_30fps": hitches,
	}


func _report() -> void:
	print("=== night bisect bench ===")
	for name in _names:
		if not _results.has(name):
			continue
		var r: Dictionary = _results[name]
		print("%-18s p50 %5.2f  avg %5.2f  p99 %5.2f  max %5.2f  <45:%3d  <30:%3d" % [
			name, r["p50_ms"], r["avg_ms"], r["p99_ms"], r["max_ms"], r["below_45fps"], r["below_30fps"]])
