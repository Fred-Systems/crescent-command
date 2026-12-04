class_name HexMap
extends RefCounted

var w: int = 0
var h: int = 0
var map_id: String = ""
var environment: String = ""
var terrain: Array = []
var visible: Array = []
var explored: Array = []

func initialize(def: Dictionary) -> void:
	map_id = str(def.get("id", "unknown"))
	environment = str(def.get("environment", "lunar_plain"))
	var size: Array = def.get("size", [16, 12])
	w = maxi(4, int(size[0]))
	h = maxi(4, int(size[1]))
	terrain = []
	visible = []
	explored = []
	for r in range(h):
		var row: String = str(def["terrain"][r])
		terrain.append(row)
		var vis_row: Array = []
		var exp_row: Array = []
		for q in range(w):
			vis_row.append(false)
			exp_row.append(false)
		visible.append(vis_row)
		explored.append(exp_row)

func in_bounds(q: int, r: int) -> bool:
	return q >= 0 and q < w and r >= 0 and r < h

func tile(q: int, r: int) -> String:
	if not in_bounds(q, r):
		return "C"
	return str(terrain[r])[q]

func blocked(q: int, r: int) -> bool:
	return CC.terrain_blocked(tile(q, r))

func buildable(q: int, r: int) -> bool:
	return CC.terrain_buildable(tile(q, r))

func is_ore(q: int, r: int) -> bool:
	return tile(q, r) == "O"

func reveal(q: int, r: int, radius: int) -> void:
	for rr in range(maxi(0, r - radius - 2), mini(h, r + radius + 3)):
		for qq in range(maxi(0, q - radius - 2), mini(w, q + radius + 3)):
			if CC.distance(q, r, qq, rr) <= radius:
				visible[rr][qq] = true
				explored[rr][qq] = true

func clear_visibility() -> void:
	for r in range(h):
		for q in range(w):
			visible[r][q] = false

func is_visible(q: int, r: int) -> bool:
	return in_bounds(q, r) and bool(visible[r][q])

func is_explored(q: int, r: int) -> bool:
	return in_bounds(q, r) and bool(explored[r][q])

func line_of_sight(aq: int, ar: int, bq: int, br: int) -> bool:
	var n: int = CC.distance(aq, ar, bq, br)
	if n <= 1:
		return true
	var a: Vector3i = CC.offset_to_cube(aq, ar)
	var b: Vector3i = CC.offset_to_cube(bq, br)
	for i in range(1, n):
		var t: float = float(i) / float(n)
		var cx: float = lerpf(float(a.x), float(b.x), t)
		var cy: float = lerpf(float(a.y), float(b.y), t)
		var cz: float = lerpf(float(a.z), float(b.z), t)
		if absf(cx - roundf(cx)) > absf(cy - roundf(cy)) and absf(cx - roundf(cx)) > absf(cz - roundf(cz)):
			cx = roundf(cx)
			cz = -cx - cy
		elif absf(cy - roundf(cy)) > absf(cz - roundf(cz)):
			cy = roundf(cy)
			cz = -cx - cy
		else:
			cz = roundf(cz)
			cy = -cx - cz
		var off: Vector2i = CC.cube_to_offset(int(roundf(cx)), int(roundf(cz)))
		if blocked(off.x, off.y):
			return false
	return true
