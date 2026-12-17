extends Node3D
class_name CityBuilder

## Procedural city for the web-swinging POC.
## Layer 1 = ground (walkable), layer 2 = buildings (webbable).
## Buildings render as merged facade meshes (grouped by palette + tint);
## collision stays per-building so webbing/landing are unchanged.

signal night_changed(is_night: bool)

enum Mode { DAY, NIGHT, TWILIGHT }

const GROUND_LAYER := 1
const BUILDING_LAYER := 2
const SWITCH_LAYER := 8

const GRID_SIZE := 30
const SPACING := 17.0
const CITY_SEED := 20261110
const GROUND_SIZE := 1200.0
const MIN_ROOF_CLEARANCE := 2.5
const FACADE_W := 256
const FACADE_H := 512
const LANDMARK_FACADE_W := 128
const LANDMARK_FACADE_H := 256
const TILE_COLS := 6
const TILE_ROWS := 4
const TILE_W_METERS := 12.0
const TILE_H_METERS := 12.0
const WINDOW_W_FRAC := 0.84
const WINDOW_H_FRAC := 0.72
const TINT_SHADES := [0.85, 0.95, 1.0, 1.05]
const SETBACK_TALL := 30.0
const SETBACK_MID := 21.0
const SHAPE_BOX := "box"
const SHAPE_PODIUM := "podium"
const SHAPE_LPLAN := "lplan"
const SHAPE_TAPER := "taper"
const SHAPE_ROUND := "round"
const POWERUP_COUNT := 24
const AIR_POWERUP_COUNT := 16
const SPOT_BIAS_RADIUS := 60.0
const SPOT_BIAS_MIN_RADIUS := 8.0
const NIGHT_LIT_EXTRA := 0.08
const NIGHT_SUN_ENERGY := 0.14
const DAY_SUN_ENERGY := 1.1
const NIGHT_SUN_COLOR := Color(0.55, 0.63, 0.95)
const DAY_SUN_COLOR := Color(1.0, 0.95, 0.85)
const DAY_AMBIENT_SKY := 0.7
const NIGHT_AMBIENT_SKY := 0.7
const TWILIGHT_AMBIENT_SKY := 0.85
const SHADOW_MAX_DISTANCE := 100.0
const NIGHT_SKY_TOP := Color(0.012, 0.02, 0.05)
const NIGHT_SKY_HORIZON := Color(0.05, 0.06, 0.1)
const NIGHT_GROUND_BOTTOM := Color(0.02, 0.025, 0.04)
const NIGHT_GROUND_HORIZON := Color(0.05, 0.06, 0.1)
const DAY_SKY_TOP := Color(0.28, 0.42, 0.62)
const DAY_SKY_HORIZON := Color(0.62, 0.65, 0.72)
const DAY_GROUND_BOTTOM := Color(0.58, 0.61, 0.68)
const DAY_GROUND_HORIZON := Color(0.62, 0.65, 0.72)
const NIGHT_FOG_COLOR := Color(0.03, 0.04, 0.07)
const DAY_FOG_COLOR := Color(0.56, 0.61, 0.7)
const NIGHT_FOG_DENSITY := 0.0012
const DAY_FOG_DENSITY := 0.0006
const DAY_FOG_HEIGHT := 16.0
const NIGHT_FOG_HEIGHT := 8.0
const DAY_FOG_HEIGHT_DENSITY := 0.022
const NIGHT_FOG_HEIGHT_DENSITY := 0.12
const DAY_FOG_SKY_AFFECT := 0.05
const BACKDROP_NIGHT_SCALE := 0.15
const BACKDROP_TWILIGHT_SCALE := 0.45
const WINDOW_WARM := Color(1.0, 0.72, 0.42)
const CLOUD_COUNT := 18
const CLOUD_MIN_Y := 170.0
const CLOUD_MAX_Y := 260.0
const CLOUD_MIN_SIZE := 90.0
const CLOUD_MAX_SIZE := 190.0
const CLOUD_SPAN := 1100.0
const CLOUD_WIND := Vector2(2.6, 0.9)
const TRAFFIC_CAR_LENGTH := 3.3
const TRAFFIC_CAR_WIDTH := 1.7
const TRAFFIC_CAR_HEIGHT := 0.7
const TRAFFIC_LANE_OFFSET := 1.0
const TRAFFIC_MIN_GAP := 10.0
const NIGHT_WALL_SCALE := 0.32
const NIGHT_LIT_FILL := 0.62
const NIGHT_LIT_DIM_FILL := 0.34
const TWILIGHT_LIT_CHANCE := 0.28
const GLASS_DAY := Color(0.3, 0.42, 0.56)
const GLASS_NIGHT := Color(0.015, 0.02, 0.032)
const LANDMARK_COLORS := [
	Color(0.82, 0.62, 0.22),
	Color(0.18, 0.62, 0.58),
	Color(0.72, 0.24, 0.34),
	Color(0.28, 0.3, 0.72),
	Color(0.55, 0.3, 0.78),
	Color(0.88, 0.4, 0.62),
	Color(0.42, 0.72, 0.3),
	Color(0.9, 0.78, 0.36),
	Color(0.3, 0.52, 0.88),
	Color(0.8, 0.45, 0.2),
]
const LANDMARK_MIN_HEIGHT := 38.0
const LANDMARK_MAX_HEIGHT := 52.0
const BEACON_RANGE := 34.0

@export var build_roof_hud := true

var spawn_point := Vector3(0.0, 30.0, 0.0)
var building_count := 0
var landmark_count := 0
var _last_landmark_color := Color.BLACK

var is_night := false
var _mode := Mode.DAY

var _rng := RandomNumberGenerator.new()
var _facade_records: Array[Dictionary] = []
var _facade_mats: Array[Dictionary] = []
var _groups := {}
var _roof_st := SurfaceTool.new()
var _ac_st := SurfaceTool.new()
var _tank_st := SurfaceTool.new()
var _marker_st := SurfaceTool.new()
var _backdrop_mats: Array[StandardMaterial3D] = []
var _sun: DirectionalLight3D
var _sky: Sky
var _procedural_sky_mat: ProceduralSkyMaterial
var _night_sky_mat: ShaderMaterial
var _sky_mat: ProceduralSkyMaterial
var _env: Environment
var _roof_mat: StandardMaterial3D
var _ac_mat: StandardMaterial3D
var _tank_mat: StandardMaterial3D
var roof_spots: Array[Vector3] = []
var _building_boxes: Array[Dictionary] = []
var _traffic_lanes: Array[Dictionary] = []
var _traffic_cars: Array[Dictionary] = []
var _traffic_body_mm: MultiMeshInstance3D
var _traffic_head_mm: MultiMeshInstance3D
var _traffic_tail_mm: MultiMeshInstance3D
var _traffic_frame := 0
var _cloud_nodes: Array[MeshInstance3D] = []


func _ready() -> void:
	_rng.seed = CITY_SEED
	_build_materials()
	_build_ground()
	_build_buildings()
	_build_traffic()
	_build_powerups()
	_build_light_rig()
	_build_backdrop()
	_build_clouds()


func _build_materials() -> void:
	var palettes := [
		Color(0.32, 0.34, 0.38),
		Color(0.42, 0.40, 0.37),
		Color(0.24, 0.28, 0.34),
		Color(0.36, 0.30, 0.28),
		Color(0.28, 0.33, 0.30),
	]
	for color in palettes:
		_facade_records.append(_make_facade_set(color, 0.16, Color.WHITE))
	_roof_mat = StandardMaterial3D.new()
	_roof_mat.albedo_color = Color(0.2, 0.21, 0.23)
	_roof_mat.roughness = 0.95
	_ac_mat = StandardMaterial3D.new()
	_ac_mat.albedo_color = Color(0.55, 0.56, 0.6)
	_ac_mat.roughness = 0.7
	_tank_mat = StandardMaterial3D.new()
	_tank_mat.albedo_color = Color(0.45, 0.42, 0.4)
	_tank_mat.roughness = 0.8


## Facade texture set for one palette: day albedo (glass windows with
## frames/mullions), night albedo (lit windows), an emission mask that
## lights the night-lit windows, a roughness/metallic spec map and a
## normal map with inset windows and raised frames.
func _make_facade_set(
	base: Color,
	lit_chance: float,
	color: Color,
	tex_w := FACADE_W,
	tex_h := FACADE_H
) -> Dictionary:
	var plan := PackedByteArray()
	plan.resize(TILE_COLS * TILE_ROWS)
	for i in plan.size():
		var roll := _rng.randf()
		if roll < lit_chance:
			plan[i] = 1
		elif roll < lit_chance + NIGHT_LIT_EXTRA:
			plan[i] = 3
	var wf := _rng.randf_range(0.52, 0.9)
	var hf := _rng.randf_range(0.45, 0.78)
	var glass := GLASS_DAY * _rng.randf_range(0.85, 1.15)
	return {
		"day": _raster_day(base, tex_w, tex_h, wf, hf, glass),
		"twilight": _raster_twilight(base, plan, tex_w, tex_h, wf, hf, glass),
		"night": _raster_night(base * NIGHT_WALL_SCALE, plan, tex_w, tex_h, wf, hf),
		"mask": _raster_mask(plan, tex_w, tex_h, wf, hf),
		"spec": _raster_spec(tex_w, tex_h, wf, hf),
		"normal": _raster_normal(tex_w, tex_h, wf, hf),
		"color": color,
		"landmark": false,
	}


func _window_rect(cell: Rect2i, wf: float, hf: float) -> Rect2i:
	var w := int(cell.size.x * wf)
	var h := int(cell.size.y * hf)
	return Rect2i(
		cell.position.x + int((cell.size.x - w) * 0.5),
		cell.position.y + int((cell.size.y - h) * 0.5),
		w, h
	)


func _window_rects(w: int, h: int, wf: float, hf: float) -> Array[Rect2i]:
	var wins: Array[Rect2i] = []
	var cell_w := float(w) / TILE_COLS
	var cell_h := float(h) / TILE_ROWS
	for row in TILE_ROWS:
		for col in TILE_COLS:
			wins.append(_window_rect(Rect2i(
				int(col * cell_w), int(row * cell_h), int(cell_w), int(cell_h)), wf, hf))
	return wins


func _speckle(img: Image, base: Color, count: int) -> void:
	for i in count:
		var shade := _rng.randf_range(-0.05, 0.05)
		img.set_pixel(_rng.randi() % img.get_width(), _rng.randi() % img.get_height(), base * (1.0 + shade))


func _raster_day(base: Color, w: int, h: int, wf: float, hf: float, glass: Color) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(base)
	_speckle(img, base, 12000)
	for win in _window_rects(w, h, wf, hf):
		var frame := base * 0.55
		img.fill_rect(win.grow(3), frame)
		var g := glass * _rng.randf_range(0.9, 1.08)
		var slices := 6
		for s in slices:
			var t := float(s) / slices
			var c := g.lerp(Color(0.55, 0.65, 0.78), t * 0.6)
			img.fill_rect(Rect2i(
				win.position.x, win.position.y + int(win.size.y * t),
				win.size.x, int(win.size.y * (t + 1.0 / slices)) - int(win.size.y * t)), c)
		var m := maxi(2, win.size.x / 24)
		img.fill_rect(Rect2i(
			win.position.x + win.size.x / 2 - m / 2, win.position.y,
			m, win.size.y), frame)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _raster_night(wall: Color, plan: PackedByteArray, w: int, h: int, wf: float, hf: float) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(wall)
	_speckle(img, wall, 12000)
	var wins := _window_rects(w, h, wf, hf)
	for i in wins.size():
		var win := wins[i]
		var kind := plan[i]
		var fill := GLASS_NIGHT * _rng.randf_range(0.7, 1.3)
		if kind != 0:
			fill = Color(1.0, 0.85, 0.55) * (NIGHT_LIT_FILL if kind == 1 else NIGHT_LIT_DIM_FILL)
		img.fill_rect(win.grow(3), wall * 0.5)
		img.fill_rect(win, fill)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _raster_mask(plan: PackedByteArray, w: int, h: int, wf: float, hf: float) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color.BLACK)
	var wins := _window_rects(w, h, wf, hf)
	for i in wins.size():
		var kind := plan[i]
		if kind == 0:
			continue
		var brightness := _rng.randf_range(0.5, 0.75) if kind == 1 else _rng.randf_range(0.3, 0.42)
		img.fill_rect(wins[i], Color(brightness, brightness, brightness))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Shared channel map: R = roughness, G = metallic. Glass is smooth and
## partially metallic so day windows pick up sky reflections.
func _raster_spec(w: int, h: int, wf: float, hf: float) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color(0.92, 0.0, 0.0))
	for win in _window_rects(w, h, wf, hf):
		img.fill_rect(win.grow(3), Color(0.55, 0.1, 0.0))
		img.fill_rect(win, Color(0.14, 0.62, 0.0))
	return ImageTexture.create_from_image(img)


func _raster_normal(w: int, h: int, wf: float, hf: float) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_L8)
	img.fill(Color(0.5, 0.5, 0.5))
	for win in _window_rects(w, h, wf, hf):
		img.fill_rect(win.grow(3), Color(0.62, 0.62, 0.62))
		img.fill_rect(win, Color(0.3, 0.3, 0.3))
	img.bump_map_to_normal_map(1.6)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Daytime facade with a scattered subset of windows painted warm, as if
## interior lights are on. This keeps walls in their daytime color and only
## the chosen windows read as lit.
func _raster_twilight(
	base: Color,
	plan: PackedByteArray,
	w: int,
	h: int,
	wf: float,
	hf: float,
	glass: Color
) -> ImageTexture:
	var img := (_raster_day(base, w, h, wf, hf, glass) as ImageTexture).get_image().duplicate()
	var wins := _window_rects(w, h, wf, hf)
	for i in wins.size():
		if plan[i] == 0:
			continue
		if _rng.randf() > TWILIGHT_LIT_CHANCE:
			continue
		var win := wins[i]
		var lit := Color(1.0, 0.88, 0.6) * _rng.randf_range(0.9, 1.1)
		# soft light spill on the wall around the window
		img.fill_rect(win.grow(14), lit * 0.42)
		img.fill_rect(win.grow(7), lit * 0.72)
		var slices := 4
		for s in slices:
			var t := float(s) / slices
			var c := lit.lerp(Color(1.08, 0.96, 0.72), t * 0.5)
			img.fill_rect(Rect2i(
				win.position.x, win.position.y + int(win.size.y * t),
				win.size.x, int(win.size.y * (t + 1.0 / slices)) - int(win.size.y * t)), c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.collision_layer = GROUND_LAYER
	ground.collision_mask = 0
	add_child(ground)

	var plane := MeshInstance3D.new()
	plane.name = "GroundMesh"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(GROUND_SIZE, GROUND_SIZE)
	plane.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _build_street_texture()
	mat.albedo_color = Color(1.0, 1.0, 1.0)
	mat.roughness = 0.92
	var repeats := GROUND_SIZE / SPACING
	mat.uv1_scale = Vector3(repeats, repeats, 1.0)
	var half := (GRID_SIZE - 1) * 0.5
	var uv_offset := fmod(half + 1.0 - repeats * 0.5, 1.0)
	if uv_offset < 0.0:
		uv_offset += 1.0
	mat.uv1_offset = Vector3(uv_offset, uv_offset, 0.0)
	plane.material_override = mat
	ground.add_child(plane)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(GROUND_SIZE, 0.5, GROUND_SIZE)
	shape.shape = box
	shape.position = Vector3(0.0, -0.25, 0.0)
	ground.add_child(shape)


## One tiled street texture aligned to the building grid: asphalt roads
## with dashed lane markings, concrete sidewalks, and building-lot pavers.
func _build_street_texture() -> ImageTexture:
	var size := 512
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var asphalt := Color(0.18, 0.19, 0.21)
	var sidewalk := Color(0.54, 0.55, 0.57)
	var lot := Color(0.24, 0.25, 0.27)
	var line := Color(0.8, 0.8, 0.78)
	var road_w := 4.2
	var sw_w := 1.6
	var half := SPACING * 0.5
	for y in size:
		for x in size:
			var wx := float(x) / size * SPACING
			var wy := float(y) / size * SPACING
			var dx := absf(wx - half)
			var dy := absf(wy - half)
			var c := lot
			var on_road := dx < road_w * 0.5 or dy < road_w * 0.5
			var on_sw := (
				(dx < road_w * 0.5 + sw_w and dx > road_w * 0.5)
				or (dy < road_w * 0.5 + sw_w and dy > road_w * 0.5))
			if on_road:
				c = asphalt
				if dx < road_w * 0.18 and int(wy / 3.0) % 2 == 0:
					c = line
				if dy < road_w * 0.18 and int(wx / 3.0) % 2 == 0:
					c = line
			elif on_sw:
				c = sidewalk
			var noise := _rng.randf_range(-0.025, 0.025)
			img.set_pixel(x, y, c * (1.0 + noise))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_buildings() -> void:
	var root := Node3D.new()
	root.name = "Buildings"
	add_child(root)
	_roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ac_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tank_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_marker_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half := (GRID_SIZE - 1) * 0.5
	var center := Vector3.ZERO
	var spawn_record := {}

	# Landmark towers sit on fixed slots relative to the grid centre, so the
	# two levers always land a short swing from spawn whatever the city size.
	var center_idx := int(floor((GRID_SIZE - 1) * 0.5))
	var landmark_offsets := [
		Vector2i(-5, -4),
		Vector2i(5, -3),
		Vector2i(-4, 5),
		Vector2i(4, 5),
		Vector2i(-7, 1),
		Vector2i(7, 1),
		Vector2i(1, -7),
		Vector2i(-1, 7),
	]
	var landmark_slots := {}
	for off in landmark_offsets:
		landmark_slots[Vector2i(center_idx + off.x, center_idx + off.y)] = true

	for gx in GRID_SIZE:
		for gz in GRID_SIZE:
			if landmark_slots.has(Vector2i(gx, gz)):
				continue
			var pos := Vector3(
				(gx - half) * SPACING + _rng.randf_range(-1.5, 1.5),
				0.0,
				(gz - half) * SPACING + _rng.randf_range(-1.5, 1.5)
			)
			if pos.length() < SPACING * 0.8:
				continue
			var dist_to_center := (pos - center).length()
			var max_dist := half * SPACING
			var center_bias := 1.0 - clampf(dist_to_center / max_dist, 0.0, 1.0)
			var height := _rng.randf_range(12.0, 22.0) + center_bias * _rng.randf_range(10.0, 30.0)
			var width := _rng.randf_range(7.0, 11.0)
			var depth := _rng.randf_range(7.0, 11.0)
			var rec_idx := _rng.randi() % _facade_records.size()
			var shade_idx := _rng.randi() % TINT_SHADES.size()
			var shape := _pick_shape(height)
			var rec := _spawn_building(root, pos, width, depth, height, rec_idx, shade_idx, shape)
			building_count += 1
			roof_spots.append(pos + Vector3(0.0, rec["top_y"] + 0.5, 0.0))
			_building_boxes.append({
				"pos": pos,
				"w": width,
				"d": depth,
				"h": height,
				"shape": shape,
			})
			if dist_to_center < SPACING:
				spawn_record = rec

	for i in landmark_offsets.size():
		var off: Vector2i = landmark_offsets[i]
		# Same grid formula as ordinary lots: the tower owns its reserved cell
		# instead of sitting half a cell diagonal from it (which clipped the
		# three neighbouring buildings).
		var pos := Vector3(
			(float(center_idx + off.x) - half) * SPACING,
			0.0,
			(float(center_idx + off.y) - half) * SPACING
		)
		# The outer ring of towers is taller than the original four, and every
		# tower draws a random colour from the expanded palette (never the
		# same colour twice in a row).
		var height := _rng.randf_range(LANDMARK_MIN_HEIGHT, LANDMARK_MAX_HEIGHT)
		if i >= 4:
			height = _rng.randf_range(46.0, 68.0)
		var width := _rng.randf_range(12.0, 15.0)
		var depth := _rng.randf_range(12.0, 15.0)
		var color: Color = LANDMARK_COLORS[_rng.randi() % LANDMARK_COLORS.size()]
		if landmark_count > 0 and color.is_equal_approx(_last_landmark_color):
			color = LANDMARK_COLORS[(LANDMARK_COLORS.find(_last_landmark_color) + 1) % LANDMARK_COLORS.size()]
		_last_landmark_color = color
		var tower := _make_landmark(pos, width, depth, height, color)
		root.add_child(tower)
		building_count += 1
		landmark_count += 1
		if i == 0:
			_spawn_day_switch(tower, pos, width, height, "DAY / NIGHT", false)
		elif i == 1:
			_spawn_day_switch(tower, pos, width, height, "DAY / TWILIGHT", true)
		roof_spots.append(pos + Vector3(0.0, height + 1.0, 0.0))
		_building_boxes.append({
			"pos": pos,
			"w": width,
			"d": depth,
			"h": height,
		})

	if spawn_record.is_empty() and building_count > 0:
		spawn_record = {"pos": Vector3.ZERO, "top_y": 20.0}
	if not spawn_record.is_empty():
		var rec_pos: Vector3 = spawn_record["pos"]
		spawn_point = rec_pos + Vector3(0.0, float(spawn_record["top_y"]) + 1.0, 0.0)

	_commit_merged_meshes(root)


## Stacked setback tiers for tall buildings; a single box for low ones.
## Entries: y0, h1 (tier top y), w/d (tier footprint), plus render flags.
func _tier_plan(w: float, d: float, h: float) -> Array:
	var groups := []
	if h >= SETBACK_TALL:
		var f0 := _rng.randf_range(0.45, 0.6)
		var f1 := _rng.randf_range(0.72, 0.82)
		groups = [
			[0.0, h * f0, 1.0],
			[h * f0, h * f1, _rng.randf_range(0.75, 0.88)],
			[h * f1, h, _rng.randf_range(0.55, 0.68)],
		]
	elif h >= SETBACK_MID:
		var f0 := _rng.randf_range(0.6, 0.75)
		groups = [
			[0.0, h * f0, 1.0],
			[h * f0, h, _rng.randf_range(0.7, 0.85)],
		]
	else:
		groups = [[0.0, h, 1.0]]
	var tiers := []
	for i in groups.size():
		var g: Array = groups[i]
		tiers.append({
			"y0": g[0],
			"h1": g[1],
			"w": w * g[2],
			"d": d * g[2],
			"top_face": i < groups.size() - 1,
			"cornice": i < groups.size() - 1,
		})
	return tiers


## Collision body + merged visual geometry for one regular building.
## The silhouette is chosen from five shapes; each decomposes into masses
## (rectangles or a cylinder) that all share the building's facade group.
func _spawn_building(
	root: Node3D,
	pos: Vector3,
	width: float,
	depth: float,
	height: float,
	rec_idx: int,
	shade_idx: int,
	shape: String
) -> Dictionary:
	var building := Node3D.new()
	building.name = "Building%03d" % building_count
	building.position = pos
	root.add_child(building)

	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = BUILDING_LAYER
	body.collision_mask = 0
	building.add_child(body)

	var st := _facade_group(rec_idx, shade_idx)
	var masses := _shape_masses(shape, width, depth, height)
	var top_y := 0.0
	for i in masses.size():
		var m: Dictionary = masses[i]
		var mh: float = float(m["y1"]) - float(m["y0"])
		var taper := float(m["taper"])
		var top_w := float(m["w"]) * taper
		var top_d := float(m["d"]) * taper
		top_y = maxf(top_y, float(m["y1"]))

		var cs := CollisionShape3D.new()
		if bool(m["round"]):
			var cyl := CylinderShape3D.new()
			cyl.radius = float(m["w"]) * 0.5
			cyl.height = mh
			cs.shape = cyl
		else:
			var box := BoxShape3D.new()
			# Average footprint: a tapered wall leans in, so the box splits
			# the difference between base and cap.
			box.size = Vector3(
				float(m["w"]) * (1.0 + taper) * 0.5,
				mh,
				float(m["d"]) * (1.0 + taper) * 0.5)
			cs.shape = box
		cs.position = Vector3(float(m["ox"]), float(m["y0"]) + mh * 0.5, float(m["oz"]))
		body.add_child(cs)

		var center := pos + Vector3(float(m["ox"]), float(m["y0"]) + mh * 0.5, float(m["oz"]))
		if bool(m["round"]):
			_add_facade_cylinder(st, center, float(m["w"]) * 0.5, mh)
		elif taper < 1.0:
			_add_facade_taper(st, center, Vector3(float(m["w"]), mh, float(m["d"])), taper)
		else:
			_add_facade_sides(st, center, Vector3(float(m["w"]), mh, float(m["d"])))

		var roof_at := pos + Vector3(float(m["ox"]), float(m["y1"]), float(m["oz"]))
		if _mass_capped(masses, i):
			if bool(m["round"]):
				_append_cylinder(_roof_st, roof_at + Vector3(0.0, 0.22, 0.0), top_w * 0.5 + 0.2, 0.45)
			else:
				_add_box_top(_roof_st, roof_at, Vector3(top_w, 0.0, top_d))
				_append_box(
					_roof_st,
					roof_at + Vector3(0.0, 0.22, 0.0),
					Vector3(top_w + 0.4, 0.45, top_d + 0.4))
		elif bool(m["round"]):
			_append_cylinder(_roof_st, roof_at + Vector3(0.0, 0.25, 0.0), top_w * 0.5 + 0.25, 0.5)
			_add_roof_prop(roof_at + Vector3(0.0, 0.5, 0.0), top_w * 0.7, top_d * 0.7)
		else:
			_append_box(
				_roof_st,
				roof_at + Vector3(0.0, 0.25, 0.0),
				Vector3(top_w + 0.4, 0.5, top_d + 0.4))
			_append_parapet(roof_at + Vector3(0.0, 0.5, 0.0), top_w + 0.4, top_d + 0.4)
			_add_roof_prop(roof_at + Vector3(0.0, 0.5, 0.0), top_w, top_d)

	_maybe_roof_marker(pos, top_y)
	return {"pos": pos, "top_y": top_y + 0.5}


## True when another mass of the same footprint sits directly on top, i.e.
## this mass is an intermediate setback tier and needs a cornice instead of
## a full roof.
func _mass_capped(masses: Array, index: int) -> bool:
	var m: Dictionary = masses[index]
	for j in masses.size():
		if j == index:
			continue
		var other: Dictionary = masses[j]
		if absf(float(other["ox"]) - float(m["ox"])) > 0.01:
			continue
		if absf(float(other["oz"]) - float(m["oz"])) > 0.01:
			continue
		if float(other["y0"]) >= float(m["y1"]) - 0.01:
			return true
	return false


func _pick_shape(height: float) -> String:
	if height < 14.0:
		return SHAPE_ROUND if _rng.randf() < 0.2 else SHAPE_BOX
	var roll := _rng.randf()
	if roll < 0.44:
		return SHAPE_BOX
	if roll < 0.63:
		return SHAPE_PODIUM
	if roll < 0.79:
		return SHAPE_LPLAN
	if roll < 0.90:
		return SHAPE_TAPER
	return SHAPE_ROUND


## Decompose a shape into masses: offset (ox/oz), footprint, y range, plus
## `round` (cylinder) and `taper` (top/bottom width ratio).
func _shape_masses(shape: String, w: float, d: float, h: float) -> Array:
	match shape:
		SHAPE_PODIUM:
			var podium_h := _rng.randf_range(6.0, 10.0)
			var tower := _tier_plan(
				w * _rng.randf_range(0.55, 0.7),
				d * _rng.randf_range(0.55, 0.7),
				h - podium_h)
			var podium := [{
				"ox": 0.0, "oz": 0.0, "w": w, "d": d,
				"y0": 0.0, "y1": podium_h, "round": false, "taper": 1.0,
			}]
			for tier in tower:
				podium.append({
					"ox": 0.0, "oz": 0.0, "w": float(tier["w"]), "d": float(tier["d"]),
					"y0": podium_h + float(tier["y0"]),
					"y1": podium_h + float(tier["h1"]),
					"round": false, "taper": 1.0,
				})
			return podium
		SHAPE_LPLAN:
			var bar := _tier_plan(w, d * 0.62, h)
			var plan := []
			for tier in bar:
				plan.append({
					"ox": 0.0, "oz": d * -0.19, "w": float(tier["w"]), "d": float(tier["d"]),
					"y0": float(tier["y0"]), "y1": float(tier["h1"]),
					"round": false, "taper": 1.0,
				})
			# Front-right wing: always shorter than the bar so the two roofs
			# never sit at the same height and z-fight.
			plan.append({
				"ox": w * 0.25, "oz": d * 0.25, "w": w * 0.5, "d": d * 0.5,
				"y0": 0.0, "y1": h * _rng.randf_range(0.45, 0.7),
				"round": false, "taper": 1.0,
			})
			return plan
		SHAPE_TAPER:
			return [{
				"ox": 0.0, "oz": 0.0, "w": w, "d": d,
				"y0": 0.0, "y1": h, "round": false,
				"taper": _rng.randf_range(0.6, 0.84),
			}]
		SHAPE_ROUND:
			var r := minf(w, d) * 0.5
			return [{
				"ox": 0.0, "oz": 0.0, "w": r * 2.0, "d": r * 2.0,
				"y0": 0.0, "y1": h, "round": true, "taper": 1.0,
			}]
		_:
			var tiers := _tier_plan(w, d, h)
			var box_masses := []
			for tier in tiers:
				box_masses.append({
					"ox": 0.0, "oz": 0.0, "w": float(tier["w"]), "d": float(tier["d"]),
					"y0": float(tier["y0"]), "y1": float(tier["h1"]),
					"round": false, "taper": 1.0,
				})
			return box_masses


func _make_landmark(pos: Vector3, width: float, depth: float, height: float, color: Color) -> Node3D:
	var rec := _make_facade_set(
		color.lightened(0.3), 0.35, color, LANDMARK_FACADE_W, LANDMARK_FACADE_H)
	rec["landmark"] = true
	var rec_idx := _facade_records.size()
	_facade_records.append(rec)
	var st := _facade_group(rec_idx, 2)
	_add_facade_sides(
		st, pos + Vector3(0.0, height * 0.5, 0.0), Vector3(width, height, depth))
	_append_box(
		_roof_st,
		pos + Vector3(0.0, height + 0.25, 0.0),
		Vector3(width + 0.4, 0.5, depth + 0.4))
	_append_parapet(pos + Vector3(0.0, height + 0.5, 0.0), width + 0.4, depth + 0.4)

	var building := Node3D.new()
	building.name = "Landmark%02d" % landmark_count
	building.position = pos
	building.add_to_group("landmarks")

	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = BUILDING_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, depth)
	shape.shape = box
	shape.position = Vector3(0.0, height * 0.5, 0.0)
	body.add_child(shape)
	building.add_child(body)

	var antenna := MeshInstance3D.new()
	antenna.name = "Antenna"
	var antenna_mesh := CylinderMesh.new()
	antenna_mesh.top_radius = 0.08
	antenna_mesh.bottom_radius = 0.16
	antenna_mesh.height = 5.0
	antenna.mesh = antenna_mesh
	var antenna_mat := StandardMaterial3D.new()
	antenna_mat.albedo_color = Color(0.75, 0.76, 0.8)
	antenna_mat.metallic = 0.6
	antenna_mat.roughness = 0.35
	antenna.material_override = antenna_mat
	antenna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	antenna.position = Vector3(0.0, height + 0.5 + 2.5, 0.0)
	building.add_child(antenna)

	var beacon_pos := Vector3(0.0, height + 0.5 + 5.3, 0.0)
	var beacon := MeshInstance3D.new()
	beacon.name = "Beacon"
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beacon_mesh := SphereMesh.new()
	beacon_mesh.radius = 0.45
	beacon_mesh.height = 0.9
	beacon.mesh = beacon_mesh
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon_mat.albedo_color = color.lightened(0.35)
	beacon.material_override = beacon_mat
	beacon.position = beacon_pos
	building.add_child(beacon)

	# Beacon glow is handled by the emissive mesh; the actual OmniLight is
	# kept tiny and dim so it does not drive per-fragment lighting cost on
	# the tower facade when the player is nearby.
	var light := OmniLight3D.new()
	light.name = "BeaconLight"
	light.light_color = color.lightened(0.3)
	light.light_energy = 0.5
	light.omni_range = 6.0
	light.shadow_enabled = false
	light.position = beacon_pos
	building.add_child(light)

	return building


func _facade_group(rec_idx: int, shade_idx: int) -> SurfaceTool:
	var key := "%d_%d" % [rec_idx, shade_idx]
	if _groups.has(key):
		return _groups[key]["st"] as SurfaceTool
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rec := _facade_records[rec_idx]
	var mat := StandardMaterial3D.new()
	_apply_group_material(mat, rec, TINT_SHADES[shade_idx])
	_groups[key] = {"st": st, "mat": mat, "rec": rec}
	return st


func _apply_group_material(mat: StandardMaterial3D, rec: Dictionary, shade: float) -> void:
	mat.albedo_texture = rec["day"]
	mat.albedo_color = Color(shade, shade, shade)
	mat.roughness = 1.0
	mat.roughness_texture = rec["spec"]
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.metallic = 1.0
	mat.metallic_texture = rec["spec"]
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	# Normal maps add a fetch per fragment; disable on mobile to save bandwidth.
	mat.normal_enabled = false


func _commit_merged_meshes(root: Node3D) -> void:
	for key in _groups:
		var entry: Dictionary = _groups[key]
		var mesh := (entry["st"] as SurfaceTool).commit()
		var mi := MeshInstance3D.new()
		mi.name = "Facade_%s" % key
		mi.mesh = mesh
		mi.material_override = entry["mat"]
		root.add_child(mi)
		_apply_facade_mode(entry["mat"] as StandardMaterial3D, entry["rec"] as Dictionary)
		_facade_mats.append({"mat": entry["mat"], "rec": entry["rec"]})

	var roof := _mesh_from(_roof_st, _roof_mat)
	roof.name = "RoofCaps"
	root.add_child(roof)
	var ac := _mesh_from(_ac_st, _ac_mat)
	ac.name = "ACUnits"
	ac.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ac)
	var tanks := _mesh_from(_tank_st, _tank_mat)
	tanks.name = "WaterTanks"
	tanks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tanks)

	var marker_mat := StandardMaterial3D.new()
	marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_mat.albedo_color = Color(0.95, 0.55, 0.1)
	var markers := _mesh_from(_marker_st, marker_mat)
	markers.name = "RoofMarkers"
	root.add_child(markers)


func _mesh_from(st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## Four side faces of one box with facade UVs that tile whole window
## tiles horizontally and whole floors vertically.
func _add_facade_sides(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var rx := maxf(1.0, ceilf(size.x / TILE_W_METERS))
	var ry := maxf(1.0, ceilf(size.y / TILE_H_METERS))
	_facade_face(st,
		center + Vector3(-hx, -hy, hz), center + Vector3(hx, -hy, hz),
		center + Vector3(hx, hy, hz), center + Vector3(-hx, hy, hz),
		rx, ry, Vector3(0.0, 0.0, 1.0))
	_facade_face(st,
		center + Vector3(hx, -hy, -hz), center + Vector3(-hx, -hy, -hz),
		center + Vector3(-hx, hy, -hz), center + Vector3(hx, hy, -hz),
		rx, ry, Vector3(0.0, 0.0, -1.0))
	_facade_face(st,
		center + Vector3(hx, -hy, hz), center + Vector3(hx, -hy, -hz),
		center + Vector3(hx, hy, -hz), center + Vector3(hx, hy, hz),
		rx, ry, Vector3(1.0, 0.0, 0.0))
	_facade_face(st,
		center + Vector3(-hx, -hy, -hz), center + Vector3(-hx, -hy, hz),
		center + Vector3(-hx, hy, hz), center + Vector3(-hx, hy, -hz),
		rx, ry, Vector3(-1.0, 0.0, 0.0))


## Four side faces of a frustum: the top footprint is `taper` times the base,
## so the walls lean inward like a setback ziggurat without the steps.
func _add_facade_taper(st: SurfaceTool, center: Vector3, size: Vector3, taper: float) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var tx := hx * taper
	var tz := hz * taper
	var rx := maxf(1.0, ceilf(hx * (1.0 + taper) / TILE_W_METERS))
	var ry := maxf(1.0, ceilf(size.y / TILE_H_METERS))
	# Slope-adjusted normals: lean the face normal back toward the axis.
	var n_z := Vector3(0.0, hz - tz, size.y).normalized()
	_facade_face(st,
		center + Vector3(-hx, -hy, hz), center + Vector3(hx, -hy, hz),
		center + Vector3(tx, hy, tz), center + Vector3(-tx, hy, tz),
		rx, ry, n_z)
	_facade_face(st,
		center + Vector3(hx, -hy, -hz), center + Vector3(-hx, -hy, -hz),
		center + Vector3(-tx, hy, -tz), center + Vector3(tx, hy, -tz),
		rx, ry, Vector3(0.0, hz - tz, -size.y).normalized())
	var n_x := Vector3(size.y, hx - tx, 0.0).normalized()
	_facade_face(st,
		center + Vector3(hx, -hy, hz), center + Vector3(hx, -hy, -hz),
		center + Vector3(tx, hy, -tz), center + Vector3(tx, hy, tz),
		rx, ry, n_x)
	_facade_face(st,
		center + Vector3(-hx, -hy, -hz), center + Vector3(-hx, -hy, hz),
		center + Vector3(-tx, hy, tz), center + Vector3(-tx, hy, -tz),
		rx, ry, Vector3(-size.y, hx - tx, 0.0).normalized())


## Round tower wall: 20 segments with radial (smooth) normals and UVs that
## keep whole window tiles around the circumference, same as the box walls.
func _add_facade_cylinder(st: SurfaceTool, center: Vector3, radius: float, height: float) -> void:
	var segments := 20
	var rx := maxf(1.0, ceilf(TAU * radius / TILE_W_METERS))
	var ry := maxf(1.0, ceilf(height / TILE_H_METERS))
	var hy := height * 0.5
	for i in segments:
		var a0 := TAU * float(i) / segments
		var a1 := TAU * float(i + 1) / segments
		var n0 := Vector3(cos(a0), 0.0, sin(a0))
		var n1 := Vector3(cos(a1), 0.0, sin(a1))
		var p0 := center + Vector3(n0.x * radius, -hy, n0.z * radius)
		var p1 := center + Vector3(n1.x * radius, -hy, n1.z * radius)
		var q0 := center + Vector3(n0.x * radius, hy, n0.z * radius)
		var q1 := center + Vector3(n1.x * radius, hy, n1.z * radius)
		# Seen from outside the left edge is a1 (angle grows leftwards), so
		# bl sits on a1 with the smaller u — matching _facade_face's layout.
		var u_l := rx * (1.0 - a1 / TAU)
		var u_r := rx * (1.0 - a0 / TAU)
		_cyl_vertex(st, p1, n1, Vector2(u_l, ry))
		_cyl_vertex(st, q1, n1, Vector2(u_l, 0.0))
		_cyl_vertex(st, q0, n0, Vector2(u_r, 0.0))
		_cyl_vertex(st, p1, n1, Vector2(u_l, ry))
		_cyl_vertex(st, q0, n0, Vector2(u_r, 0.0))
		_cyl_vertex(st, p0, n0, Vector2(u_r, ry))


func _cyl_vertex(st: SurfaceTool, pos: Vector3, normal: Vector3, uv: Vector2) -> void:
	st.set_normal(normal)
	st.set_uv(uv)
	st.add_vertex(pos)


## Solid cylinder slab: roof deck / cornice cap for round towers.
func _append_cylinder(st: SurfaceTool, center: Vector3, radius: float, height: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	st.append_from(mesh, 0, Transform3D(Basis.IDENTITY, center))


## Corners given as bottom-left, bottom-right, top-right, top-left as seen
## from outside; emits CCW (bl, tl, tr) and (bl, tr, br).
func _facade_face(
	st: SurfaceTool,
	bl: Vector3,
	br: Vector3,
	tr: Vector3,
	tl: Vector3,
	rx: float,
	ry: float,
	normal: Vector3
) -> void:
	var corners := [bl, br, tr, tl]
	var uvs := [Vector2(0.0, ry), Vector2(rx, ry), Vector2(rx, 0.0), Vector2(0.0, 0.0)]
	for idx in [[0, 3, 2], [0, 2, 1]]:
		for i in idx:
			st.set_normal(normal)
			st.set_uv(uvs[i])
			st.add_vertex(corners[i])


func _add_box_top(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var normal := Vector3.UP
	var corners := [
		center + Vector3(-hx, 0.0, -hz),
		center + Vector3(hx, 0.0, -hz),
		center + Vector3(hx, 0.0, hz),
		center + Vector3(-hx, 0.0, hz),
	]
	for idx in [[0, 3, 2], [0, 2, 1]]:
		for i in idx:
			st.set_normal(normal)
			st.set_uv(Vector2.ZERO)
			st.add_vertex(corners[i])


func _append_box(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	st.append_from(mesh, 0, Transform3D(Basis.IDENTITY, center))


func _append_parapet(base: Vector3, w: float, d: float) -> void:
	var t := 0.22
	var ph := 0.38
	var y := base.y + ph * 0.5
	_append_box(_roof_st, Vector3(base.x, y, base.z + (d * 0.5 - t * 0.5)), Vector3(w, ph, t))
	_append_box(_roof_st, Vector3(base.x, y, base.z - (d * 0.5 - t * 0.5)), Vector3(w, ph, t))
	_append_box(_roof_st, Vector3(base.x + (w * 0.5 - t * 0.5), y, base.z), Vector3(t, ph, d - t * 2.0))
	_append_box(_roof_st, Vector3(base.x - (w * 0.5 - t * 0.5), y, base.z), Vector3(t, ph, d - t * 2.0))


## Green/purple neon corner strips were removed entirely: they only showed
## at night, and the extra unshaded geometry hurt night frame rate.


func _add_roof_prop(base: Vector3, width: float, depth: float) -> void:
	var roll := _rng.randf()
	if roll >= 0.3:
		return
	var x := _rng.randf_range(-(width * 0.5 - 1.6), width * 0.5 - 1.6)
	var z := _rng.randf_range(-(depth * 0.5 - 1.6), depth * 0.5 - 1.6)
	if roll < 0.18:
		var ac := BoxMesh.new()
		ac.size = Vector3(1.4, 0.7, 1.1)
		_ac_st.append_from(ac, 0, Transform3D(
			Basis.IDENTITY, Vector3(base.x + x, base.y + 0.35, base.z + z)))
	else:
		var tank := CylinderMesh.new()
		tank.top_radius = 0.55
		tank.bottom_radius = 0.6
		tank.height = 1.1
		_tank_st.append_from(tank, 0, Transform3D(
			Basis.IDENTITY, Vector3(base.x + x, base.y + 0.55, base.z + z)))


func _maybe_roof_marker(pos: Vector3, height: float) -> void:
	if not build_roof_hud or _rng.randf() >= 0.06:
		return
	var marker := BoxMesh.new()
	marker.size = Vector3(1.2, 1.2, 1.2)
	_marker_st.append_from(marker, 0, Transform3D(
		Basis.IDENTITY, pos + Vector3(0.0, height + 0.7, 0.0)))


func _spawn_day_switch(
	landmark: Node3D,
	pos: Vector3,
	width: float,
	height: float,
	label: String,
	twilight: bool
) -> void:
	var sw := DaySwitch.new()
	sw.name = "DaySwitch"
	sw.label_text = label
	sw.position = pos + Vector3(width * 0.28, height + 0.5, width * 0.28)
	if twilight:
		sw.toggled.connect(_on_twilight_switch_toggled)
	else:
		sw.toggled.connect(_on_switch_toggled)
	add_child(sw)


func _on_switch_toggled(switch_is_night: bool) -> void:
	set_mode(Mode.NIGHT if switch_is_night else Mode.DAY)


func _on_twilight_switch_toggled(switch_is_twilight: bool) -> void:
	set_mode(Mode.TWILIGHT if switch_is_twilight else Mode.DAY)


## Swap the whole city between day, night, and twilight: sun/sky/fog,
## window emission on every facade, and dimmed unshaded backdrop silhouettes.
func set_mode(mode: Mode) -> void:
	if _mode == mode:
		return
	_mode = mode
	is_night = mode != Mode.DAY
	_apply_mode_lighting()
	for entry in _facade_mats:
		_apply_facade_mode(entry["mat"] as StandardMaterial3D, entry["rec"] as Dictionary)
	for mat in _backdrop_mats:
		var scale := 1.0
		match _mode:
			Mode.NIGHT:
				scale = BACKDROP_NIGHT_SCALE
			Mode.TWILIGHT:
				scale = BACKDROP_TWILIGHT_SCALE
		mat.albedo_color = (mat.get_meta("base") as Color) * scale
	if _sky != null:
		_sky.sky_material = _procedural_sky_mat if mode == Mode.DAY else _night_sky_mat
	if _env != null:
		_env.glow_enabled = mode == Mode.TWILIGHT
	for cloud in _cloud_nodes:
		cloud.visible = mode == Mode.DAY
	night_changed.emit(is_night)


func set_night(night: bool) -> void:
	set_mode(Mode.NIGHT if night else Mode.DAY)


func toggle_night() -> void:
	set_night(not is_night)


func _apply_facade_mode(mat: StandardMaterial3D, rec: Dictionary) -> void:
	match _mode:
		Mode.DAY:
			mat.albedo_texture = rec["day"]
			mat.emission_texture = null
			# No mask here — ADD keeps the uniform landmark glow working.
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			if rec["landmark"]:
				mat.emission_enabled = true
				mat.emission = (rec["color"] as Color) * 0.25
				mat.emission_energy_multiplier = 0.6
			else:
				mat.emission_enabled = false
		Mode.NIGHT:
			mat.albedo_texture = rec["night"]
			mat.emission_enabled = true
			mat.emission_texture = rec["mask"]
			# The default emission operator is ADD, which dumps the raw
			# emission color onto every texel regardless of the mask (walls
			# glow cream at night). MULTIPLY gates emission by the mask so
			# only lit windows glow.
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			if rec["landmark"]:
				mat.emission = (rec["color"] as Color).lightened(0.2)
				mat.emission_energy_multiplier = 1.15
			else:
				mat.emission = WINDOW_WARM
				mat.emission_energy_multiplier = 0.45
		Mode.TWILIGHT:
			mat.albedo_texture = rec["twilight"]
			mat.emission_enabled = false
			mat.emission_texture = null


func _apply_mode_lighting() -> void:
	if _sun != null:
		# Night sun energy is 0.14 — shadows re-rendered per frame are pure
		# waste there, and shadow cost matters on the mobile GPU.
		_sun.shadow_enabled = _mode != Mode.NIGHT
		match _mode:
			Mode.DAY:
				_sun.light_energy = DAY_SUN_ENERGY
				_sun.light_color = DAY_SUN_COLOR
			Mode.NIGHT:
				_sun.light_energy = NIGHT_SUN_ENERGY
				_sun.light_color = NIGHT_SUN_COLOR
			Mode.TWILIGHT:
				_sun.light_energy = 0.55
				_sun.light_color = Color(0.72, 0.78, 1.0)
	if _sky_mat != null:
		match _mode:
			Mode.DAY:
				_sky_mat.sky_top_color = DAY_SKY_TOP
				_sky_mat.sky_horizon_color = DAY_SKY_HORIZON
				_sky_mat.ground_bottom_color = DAY_GROUND_BOTTOM
				_sky_mat.ground_horizon_color = DAY_GROUND_HORIZON
			_:
				_sky_mat.sky_top_color = NIGHT_SKY_TOP
				_sky_mat.sky_horizon_color = NIGHT_SKY_HORIZON
				_sky_mat.ground_bottom_color = NIGHT_GROUND_BOTTOM
				_sky_mat.ground_horizon_color = NIGHT_GROUND_HORIZON
	if _env != null:
		match _mode:
			Mode.DAY:
				_env.fog_light_color = DAY_FOG_COLOR
				_env.fog_density = DAY_FOG_DENSITY
				_env.fog_height = DAY_FOG_HEIGHT
				_env.fog_height_density = DAY_FOG_HEIGHT_DENSITY
				_env.fog_sky_affect = DAY_FOG_SKY_AFFECT
				_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
				_env.ambient_light_sky_contribution = DAY_AMBIENT_SKY
			Mode.NIGHT:
				_env.fog_light_color = NIGHT_FOG_COLOR
				_env.fog_density = NIGHT_FOG_DENSITY
				_env.fog_height = NIGHT_FOG_HEIGHT
				_env.fog_height_density = NIGHT_FOG_HEIGHT_DENSITY
				_env.fog_sky_affect = 0.2
				_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
				_env.ambient_light_sky_contribution = NIGHT_AMBIENT_SKY
			Mode.TWILIGHT:
				_env.fog_light_color = Color(0.14, 0.15, 0.2)
				_env.fog_density = 0.0008
				_env.fog_height = 12.0
				_env.fog_height_density = 0.025
				_env.fog_sky_affect = 0.08
				_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
				_env.ambient_light_color = Color(0.38, 0.4, 0.46)
				_env.ambient_light_energy = 0.75


func _process(delta: float) -> void:
	_update_traffic(delta)
	_update_clouds(delta)


func _update_clouds(delta: float) -> void:
	if _cloud_nodes.is_empty() or delta <= 0.0:
		return
	var half := CLOUD_SPAN * 0.5
	for mi in _cloud_nodes:
		var speed := float(mi.get_meta("speed"))
		mi.position.x += CLOUD_WIND.x * speed * delta
		mi.position.z += CLOUD_WIND.y * speed * delta
		if mi.position.x > half:
			mi.position.x -= CLOUD_SPAN
		elif mi.position.x < -half:
			mi.position.x += CLOUD_SPAN
		if mi.position.z > half:
			mi.position.z -= CLOUD_SPAN
		elif mi.position.z < -half:
			mi.position.z += CLOUD_SPAN


## Soft drifting cumulus for day mode: flat noise-textured quads high above
## the grid, unshaded so the mobile GPU pays no lighting, no shadow casting.
func _build_clouds() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _make_cloud_texture()
	mat.albedo_color = Color(1.0, 0.98, 0.96)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_fog = true
	var container := Node3D.new()
	container.name = "Clouds"
	add_child(container)
	for i in CLOUD_COUNT:
		var mi := MeshInstance3D.new()
		mi.name = "Cloud%d" % i
		var size := _rng.randf_range(CLOUD_MIN_SIZE, CLOUD_MAX_SIZE)
		var pm := PlaneMesh.new()
		pm.size = Vector2(size, size * _rng.randf_range(0.6, 0.9))
		mi.mesh = pm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fade := _rng.randf_range(0.08, 0.22)
		mi.transparency = fade
		mi.rotation = Vector3(
			deg_to_rad(_rng.randf_range(-7.0, 7.0)),
			deg_to_rad(_rng.randf_range(0.0, 360.0)),
			deg_to_rad(_rng.randf_range(-7.0, 7.0))
		)
		mi.position = Vector3(
			_rng.randf_range(-CLOUD_SPAN, CLOUD_SPAN) * 0.5,
			_rng.randf_range(CLOUD_MIN_Y, CLOUD_MAX_Y),
			_rng.randf_range(-CLOUD_SPAN, CLOUD_SPAN) * 0.5
		)
		mi.set_meta("speed", _rng.randf_range(0.7, 1.35))
		container.add_child(mi)
		# two offset, tilted companion quads so each cloud reads as a clump
		# instead of one flat pancake
		for j in 2:
			var quad := MeshInstance3D.new()
			quad.name = "Quad%d_%d" % [i, j]
			var pm2 := PlaneMesh.new()
			pm2.size = pm.size * _rng.randf_range(0.55, 0.8)
			quad.mesh = pm2
			quad.material_override = mat
			quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			quad.transparency = fade
			quad.position = Vector3(
				_rng.randf_range(-0.18, 0.18) * size,
				_rng.randf_range(-3.0, 3.0),
				_rng.randf_range(-0.18, 0.18) * size
			)
			quad.rotation = Vector3(
				deg_to_rad(_rng.randf_range(-8.0, 8.0)),
				deg_to_rad(_rng.randf_range(0.0, 360.0)),
				deg_to_rad(_rng.randf_range(-8.0, 8.0))
			)
			mi.add_child(quad)
		_cloud_nodes.append(mi)


## Puffy alpha blob: fbm noise gated by a radial falloff so quads have no
## hard rectangular edges.
func _make_cloud_texture() -> ImageTexture:
	var size := 256
	var noise := FastNoiseLite.new()
	noise.seed = CITY_SEED
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.009
	noise.fractal_octaves = 3
	var detail := FastNoiseLite.new()
	detail.seed = CITY_SEED + 1
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	detail.frequency = 0.05
	detail.fractal_octaves = 2
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var nx := float(x) / size * 2.0 - 1.0
			var ny := float(y) / size * 2.0 - 1.0
			var r := sqrt(nx * nx + ny * ny)
			var broad := noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var fine := detail.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var n := broad * 0.75 + fine * 0.35
			var a := clampf(n * 1.75 - 0.38, 0.0, 1.0) * (1.0 - smoothstep(0.55, 0.95, r))
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _update_traffic(delta: float) -> void:
	if _traffic_body_mm == null or _traffic_cars.is_empty():
		return
	# Cars crawl at 7-11 m/s, so refreshing the MultiMesh buffers every other
	# frame is invisible and halves the per-frame CPU + upload cost.
	if delta > 0.0:
		_traffic_frame += 1
		if _traffic_frame % 2 == 1:
			return
	var body_mm := _traffic_body_mm.multimesh
	var head_mm := _traffic_head_mm.multimesh
	var tail_mm := _traffic_tail_mm.multimesh
	for i in _traffic_cars.size():
		var car: Dictionary = _traffic_cars[i]
		var lane: Dictionary = _traffic_lanes[car["lane"]]
		car["dist"] = float(car["dist"]) + float(car["speed"]) * delta
		if float(car["dist"]) > float(lane["length"]):
			car["dist"] = float(car["dist"]) - float(lane["length"])
		var t := _car_transform(car)
		body_mm.set_instance_transform(i, t["body"])
		head_mm.set_instance_transform(i, t["head"])
		tail_mm.set_instance_transform(i, t["tail"])


func _car_transform(car: Dictionary) -> Dictionary:
	var lane: Dictionary = _traffic_lanes[car["lane"]]
	var pos: Vector3 = lane["start"] + lane["dir"] * float(car["dist"])
	var forward: Vector3 = lane["dir"]
	var right := forward.cross(Vector3.UP).normalized()
	var basis := Basis(right, Vector3.UP, forward)
	var body := Transform3D(basis, pos)
	return {
		"body": body,
		"head": body * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, TRAFFIC_CAR_LENGTH * 0.45)),
		"tail": body * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -TRAFFIC_CAR_LENGTH * 0.45)),
	}


func _build_traffic() -> void:
	_traffic_lanes = _compute_traffic_lanes()
	var container := Node3D.new()
	container.name = "Traffic"
	add_child(container)

	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(TRAFFIC_CAR_WIDTH, TRAFFIC_CAR_HEIGHT, TRAFFIC_CAR_LENGTH)
	var head_mesh := _make_light_pair_mesh()
	var tail_mesh := _make_light_pair_mesh()

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.12, 0.13, 0.15)
	body_mat.roughness = 0.45
	body_mat.metallic = 0.35
	var head_mat := StandardMaterial3D.new()
	head_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	head_mat.albedo_color = Color(0.95, 0.95, 0.9)
	var tail_mat := StandardMaterial3D.new()
	tail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tail_mat.albedo_color = Color(0.95, 0.18, 0.15)

	var count := 0
	for lane in _traffic_lanes:
		var lane_len: float = lane["length"]
		var cars_for_lane := maxi(2, int(lane_len / 38.0))
		var used: Array[float] = []
		for c in cars_for_lane:
			var dist := _rng.randf_range(0.0, lane_len)
			var attempts := 8
			while attempts > 0 and _too_close(dist, used):
				dist = _rng.randf_range(0.0, lane_len)
				attempts -= 1
			used.append(dist)
			_traffic_cars.append({
				"lane": _traffic_lanes.find(lane),
				"dist": dist,
				"speed": lane["speed"] * _rng.randf_range(0.85, 1.15),
			})
			count += 1

	_traffic_body_mm = _make_traffic_multimesh(container, "Bodies", body_mesh, body_mat, count)
	_traffic_head_mm = _make_traffic_multimesh(container, "Headlights", head_mesh, head_mat, count)
	_traffic_tail_mm = _make_traffic_multimesh(container, "Taillights", tail_mesh, tail_mat, count)
	_update_traffic(0.0)


func _too_close(dist: float, used: Array[float]) -> bool:
	for d in used:
		if absf(dist - d) < TRAFFIC_MIN_GAP:
			return true
	return false


func _make_light_pair_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.32, 0.16, 0.12)
	st.append_from(bulb, 0, Transform3D(Basis.IDENTITY, Vector3(-TRAFFIC_CAR_WIDTH * 0.32, 0.0, 0.0)))
	st.append_from(bulb, 0, Transform3D(Basis.IDENTITY, Vector3(TRAFFIC_CAR_WIDTH * 0.32, 0.0, 0.0)))
	return st.commit()


func _make_traffic_multimesh(
	parent: Node3D,
	name: String,
	mesh: Mesh,
	mat: Material,
	count: int
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.name = name
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _compute_traffic_lanes() -> Array[Dictionary]:
	var lanes: Array[Dictionary] = []
	var half := (GRID_SIZE - 1) * 0.5
	var min_c := -half * SPACING
	var max_c := half * SPACING
	# Roads run between the building columns/rows, not through them.
	for k in GRID_SIZE + 1:
		var x := (float(k) - half - 0.5) * SPACING
		lanes.append({
			"start": Vector3(x + TRAFFIC_LANE_OFFSET, TRAFFIC_CAR_HEIGHT * 0.5, min_c),
			"dir": Vector3(0.0, 0.0, 1.0),
			"length": max_c - min_c,
			"speed": _rng.randf_range(7.0, 11.0),
		})
		lanes.append({
			"start": Vector3(x - TRAFFIC_LANE_OFFSET, TRAFFIC_CAR_HEIGHT * 0.5, max_c),
			"dir": Vector3(0.0, 0.0, -1.0),
			"length": max_c - min_c,
			"speed": _rng.randf_range(7.0, 11.0),
		})
	for k in GRID_SIZE + 1:
		var z := (float(k) - half - 0.5) * SPACING
		lanes.append({
			"start": Vector3(min_c, TRAFFIC_CAR_HEIGHT * 0.5, z - TRAFFIC_LANE_OFFSET),
			"dir": Vector3(1.0, 0.0, 0.0),
			"length": max_c - min_c,
			"speed": _rng.randf_range(7.0, 11.0),
		})
		lanes.append({
			"start": Vector3(max_c, TRAFFIC_CAR_HEIGHT * 0.5, z + TRAFFIC_LANE_OFFSET),
			"dir": Vector3(-1.0, 0.0, 0.0),
			"length": max_c - min_c,
			"speed": _rng.randf_range(7.0, 11.0),
		})
	return lanes


func _build_powerups() -> void:
	var container := Node3D.new()
	container.name = "PowerUps"
	add_child(container)
	var kinds := PowerUp.KINDS
	for i in POWERUP_COUNT:
		if roof_spots.is_empty():
			break
		var spot := roof_spots[_rng.randi() % roof_spots.size()]
		var pickup := PowerUp.new()
		pickup.kind = kinds[i % kinds.size()]
		pickup.spot_kind = "roof"
		pickup.position = spot + Vector3(0.0, 1.1, 0.0)
		container.add_child(pickup)
	for i in AIR_POWERUP_COUNT:
		var pickup := PowerUp.new()
		pickup.kind = kinds[(POWERUP_COUNT + i) % kinds.size()]
		pickup.spot_kind = "air"
		pickup.position = random_air_spot()
		container.add_child(pickup)


func random_roof_spot() -> Vector3:
	if roof_spots.is_empty():
		return Vector3.ZERO
	return roof_spots[_rng.randi() % roof_spots.size()] + Vector3(0.0, 1.1, 0.0)


func random_air_spot() -> Vector3:
	var bounds := (GRID_SIZE - 1) * 0.5 * SPACING
	for attempt in 24:
		var p := Vector3(
			_rng.randf_range(-bounds, bounds),
			_rng.randf_range(14.0, 44.0),
			_rng.randf_range(-bounds, bounds)
		)
		if p.length() < SPACING * 1.2:
			continue
		if not _inside_building(p):
			return p
	return Vector3(0.0, 30.0, 0.0)


func roof_spot_near(from: Vector3) -> Vector3:
	if roof_spots.is_empty():
		return Vector3.ZERO
	var best := roof_spots[0]
	var best_dist := best.distance_squared_to(from)
	for spot in roof_spots:
		var d := spot.distance_squared_to(from)
		if d < best_dist:
			best_dist = d
			best = spot
	return best + Vector3(0.0, 1.1, 0.0)


func air_spot_near(from: Vector3) -> Vector3:
	for attempt in 24:
		var dir := Vector3(
			_rng.randf() * 2.0 - 1.0,
			_rng.randf() * 2.0 - 1.0,
			_rng.randf() * 2.0 - 1.0
		)
		if dir.length_squared() < 0.0001:
			continue
		var p := from + dir.normalized() * _rng.randf_range(SPOT_BIAS_MIN_RADIUS, SPOT_BIAS_RADIUS)
		p.y = clampf(p.y, 14.0, 44.0)
		if p.length() < SPACING * 1.2:
			continue
		if not _inside_building(p):
			return p
	return random_air_spot()


func _inside_building(p: Vector3) -> bool:
	for box in _building_boxes:
		var pos: Vector3 = box["pos"]
		if absf(p.x - pos.x) < float(box["w"]) * 0.5 + 0.6 \
				and absf(p.z - pos.z) < float(box["d"]) * 0.5 + 0.6 \
				and p.y < float(box["h"]) + 1.0:
			return true
	return false


func _build_backdrop() -> void:
	# Radii sit outside the playable grid (GRID_SIZE * SPACING / 2 ≈ 246m)
	# so the silhouette ring never pokes into the streets.
	_add_backdrop_boxes(
		"SkylineNear", 70, 290.0, 370.0,
		Vector3(7.0, 14.0, 7.0), Vector3(16.0, 48.0, 16.0),
		Color(0.4, 0.43, 0.5)
	)
	_add_backdrop_boxes(
		"SkylineFar", 90, 440.0, 560.0,
		Vector3(9.0, 20.0, 9.0), Vector3(20.0, 62.0, 20.0),
		Color(0.48, 0.51, 0.58)
	)
	_add_backdrop_mountains()


func _add_backdrop_boxes(
	name: String,
	count: int,
	radius_min: float,
	radius_max: float,
	size_min: Vector3,
	size_max: Vector3,
	color: Color
) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.set_meta("base", color)
	_backdrop_mats.append(mat)

	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var angle := TAU * float(i) / float(count) + _rng.randf_range(-0.035, 0.035)
		var r := _rng.randf_range(radius_min, radius_max)
		var w := _rng.randf_range(size_min.x, size_max.x)
		var h := _rng.randf_range(size_min.y, size_max.y)
		var d := _rng.randf_range(size_min.z, size_max.z)
		var pos := Vector3(cos(angle) * r, h * 0.5, sin(angle) * r)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(w, h, d)), pos))
	var instance := MultiMeshInstance3D.new()
	instance.name = name
	instance.multimesh = mm
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _add_backdrop_mountains() -> void:
	var base := Color(0.55, 0.58, 0.66)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = base
	mat.set_meta("base", base)
	_backdrop_mats.append(mat)

	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.06
	mesh.bottom_radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var count := 16
	mm.instance_count = count
	for i in count:
		var angle := TAU * float(i) / float(count) + _rng.randf_range(-0.09, 0.09)
		var r := _rng.randf_range(450.0, 540.0)
		var w := _rng.randf_range(90.0, 170.0)
		var h := _rng.randf_range(60.0, 150.0)
		var pos := Vector3(cos(angle) * r, h * 0.5 - 4.0, sin(angle) * r)
		var basis := Basis.from_scale(Vector3(w, h, w * _rng.randf_range(0.7, 1.3)))
		mm.set_instance_transform(i, Transform3D(basis, pos))
	var instance := MultiMeshInstance3D.new()
	instance.name = "Mountains"
	instance.multimesh = mm
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _build_light_rig() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.light_energy = DAY_SUN_ENERGY
	sun.light_color = DAY_SUN_COLOR
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = SHADOW_MAX_DISTANCE
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.85
	add_child(sun)
	_sun = sun

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = DAY_SKY_TOP
	sky_mat.sky_horizon_color = DAY_SKY_HORIZON
	sky_mat.ground_bottom_color = DAY_GROUND_BOTTOM
	sky_mat.ground_horizon_color = DAY_GROUND_HORIZON
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = DAY_AMBIENT_SKY
	env.fog_enabled = true
	env.fog_light_color = DAY_FOG_COLOR
	env.fog_density = DAY_FOG_DENSITY
	env.fog_height = DAY_FOG_HEIGHT
	env.fog_height_density = DAY_FOG_HEIGHT_DENSITY
	env.fog_sky_affect = DAY_FOG_SKY_AFFECT
	env.glow_enabled = false
	env.glow_intensity = 0.55
	env.glow_strength = 0.65
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.55
	env.glow_hdr_scale = 1.0
	var night_mat := ShaderMaterial.new()
	night_mat.shader = load("res://assets/shaders/night_sky.gdshader")
	# The night shader reads TIME (twinkle + meteors), which marks the sky
	# dirty every frame — the radiance cubemap is re-baked every frame no
	# matter what. QUALITY would importance-sample all GGX layers on each of
	# those bakes (measured ~0.4ms/frame slower than REALTIME, with an
	# occasional multi-ms spike); REALTIME uses the fast filter instead.
	# The fast filter requires a 256px cubemap, so pin it explicitly.
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	_sky = sky
	_procedural_sky_mat = sky_mat
	_night_sky_mat = night_mat
	_sky_mat = sky_mat
	_env = env

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnv"
	world_env.environment = env
	add_child(world_env)
