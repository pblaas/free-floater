extends SceneTree

## Count AABB overlaps between landmark towers and ordinary buildings.


func _init() -> void:
	var city: CityBuilder = CityBuilder.new()
	city.name = "OverlapCity"
	root.add_child(city)
	await process_frame
	var boxes: Array = city._building_boxes
	var landmarks := []
	var others := []
	for box in boxes:
		if not box.has("shape"):
			landmarks.append(box)
		else:
			others.append(box)
	print("landmarks=%d buildings=%d" % [landmarks.size(), others.size()])
	var hits := 0
	var worst := 0.0
	for lm in landmarks:
		var lp: Vector3 = lm["pos"]
		var lw: float = float(lm["w"]) * 0.5 + 0.2
		var ld: float = float(lm["d"]) * 0.5 + 0.2
		for b in others:
			var bp: Vector3 = b["pos"]
			var bx: float = absf(lp.x - bp.x) - (lw + float(b["w"]) * 0.5 + 0.2)
			var bz: float = absf(lp.z - bp.z) - (ld + float(b["d"]) * 0.5 + 0.2)
			if bx < 0.0 and bz < 0.0:
				hits += 1
				worst = maxf(worst, maxf(-bx, -bz))
	print("landmark/building overlaps: %d (worst penetration %.2fm)" % [hits, worst])
	var build_hits := 0
	var build_worst := 0.0
	for i in others.size():
		var a: Dictionary = others[i]
		var ap: Vector3 = a["pos"]
		var aw: float = float(a["w"]) * 0.5 + 0.2
		var ad: float = float(a["d"]) * 0.5 + 0.2
		for j in range(i + 1, others.size()):
			var b: Dictionary = others[j]
			var bp: Vector3 = b["pos"]
			var bx: float = absf(ap.x - bp.x) - (aw + float(b["w"]) * 0.5 + 0.2)
			var bz: float = absf(ap.z - bp.z) - (ad + float(b["d"]) * 0.5 + 0.2)
			if bx < 0.0 and bz < 0.0:
				build_hits += 1
				build_worst = maxf(build_worst, maxf(-bx, -bz))
	print("building/building overlaps: %d (worst penetration %.2fm)" % [build_hits, build_worst])
	city.free()
	quit(0 if hits == 0 and build_hits == 0 else 1)
