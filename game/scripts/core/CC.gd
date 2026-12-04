class_name CC
extends RefCounted

const HEX_SIZE: float = 48.0
const SQRT3: float = 1.7320508075688772
const BLOCKED := ["C", "R", "L"]
const BUILDABLE := ["P", "O", "I", "F", "X"]

static func hex_to_pixel(q: int, r: int) -> Vector2:
	return Vector2(HEX_SIZE * 1.5 * float(q), HEX_SIZE * SQRT3 * (float(r) + 0.5 * float(q & 1)))

static func pixel_to_hex(pos: Vector2) -> Vector2i:
	var qf: float = pos.x / (HEX_SIZE * 1.5)
	var rf: float = pos.y / (HEX_SIZE * SQRT3) - 0.5 * qf
	var xf: float = qf
	var zf: float = rf
	var yf: float = -xf - zf
	var rx: int = int(round(xf))
	var ry: int = int(round(yf))
	var rz: int = int(round(zf))
	var dx: float = absf(float(rx) - xf)
	var dy: float = absf(float(ry) - yf)
	var dz: float = absf(float(rz) - zf)
	if dx > dy and dx > dz:
		rx = -ry - rz
	elif dy > dz:
		ry = -rx - rz
	else:
		rz = -rx - ry
	return cube_to_offset(rx, rz)

static func cube_to_offset(x: int, z: int) -> Vector2i:
	return Vector2i(x, z + (x - (x & 1)) / 2)

static func offset_to_cube(q: int, r: int) -> Vector3i:
	var x: int = q
	var z: int = r - (q - (q & 1)) / 2
	return Vector3i(x, -x - z, z)

static func distance(aq: int, ar: int, bq: int, br: int) -> int:
	var a: Vector3i = offset_to_cube(aq, ar)
	var b: Vector3i = offset_to_cube(bq, br)
	return maxi(absi(a.x - b.x), maxi(absi(a.y - b.y), absi(a.z - b.z)))

static func neighbors(q: int, r: int) -> Array:
	var even: Array = [[1, 0], [1, -1], [0, -1], [-1, -1], [-1, 0], [0, 1]]
	var odd: Array = [[1, 1], [1, 0], [0, -1], [-1, 0], [-1, 1], [0, 1]]
	var dirs: Array = odd if (q & 1) == 1 else even
	var out: Array = []
	for d in dirs:
		out.append([q + d[0], r + d[1]])
	return out

static func terrain_blocked(tile: String) -> bool:
	return BLOCKED.has(tile)

static func terrain_buildable(tile: String) -> bool:
	return BUILDABLE.has(tile)

static func hex_color(tile: String) -> Color:
	match tile:
		"P": return Color(0.27, 0.29, 0.35)
		"O": return Color(0.42, 0.37, 0.27)
		"C": return Color(0.14, 0.16, 0.22)
		"R": return Color(0.38, 0.38, 0.43)
		"I": return Color(0.47, 0.60, 0.68)
		"L": return Color(0.55, 0.19, 0.11)
		"F": return Color(0.24, 0.28, 0.33)
		"X": return Color(0.33, 0.31, 0.38)
	return Color(0.25, 0.27, 0.32)

static func category_color(category: String) -> Color:
	match category:
		"command": return Color(0.50, 0.83, 1.0)
		"energy": return Color(1.0, 0.79, 0.28)
		"resource": return Color(0.85, 0.62, 0.36)
		"relay": return Color(0.35, 0.72, 1.0)
		"defense": return Color(1.0, 0.42, 0.42)
		"artillery": return Color(0.84, 0.51, 0.97)
		"missiles": return Color(1.0, 0.42, 0.60)
		"radar": return Color(0.57, 0.65, 1.0)
		"repair": return Color(0.66, 0.89, 0.29)
		"research": return Color(0.36, 0.49, 0.99)
		"comms": return Color(0.61, 0.55, 1.0)
		"special": return Color(0.72, 0.43, 0.97)
	return Color(0.7, 0.8, 0.9)

static func format_number(v: float) -> String:
	if v >= 10000.0:
		return "%0.1fk" % (v / 1000.0)
	if v >= 100.0:
		return str(int(v))
	return "%0.1f" % v
