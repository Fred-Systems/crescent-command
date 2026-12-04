class_name ProjectileState
extends RefCounted

var kind: String = "weapon"
var owner: int = 0
var from_q: int = 0
var from_r: int = 0
var to_q: int = 0
var to_r: int = 0
var start_pos: Vector2 = Vector2.ZERO
var end_pos: Vector2 = Vector2.ZERO
var pos: Vector2 = Vector2.ZERO
var t: float = 0.0
var duration: float = 1.0
var arc_height: float = 60.0
var weapon_id: String = ""
var building_id: String = ""
var payload_id: String = ""
var damage: float = 0.0
var aoe: float = 0.0
var color: Color = Color.WHITE
var special: String = ""
var accuracy: float = 1.0
var intercepted: bool = false
var dead: bool = false
var damage_mult: float = 1.0
var target_key: String = ""

func update_position(delta: float) -> void:
	t = clampf(t + delta / maxf(0.05, duration), 0.0, 1.0)
	var linear: Vector2 = start_pos.lerp(end_pos, t)
	pos = linear + Vector2(0, -sin(PI * t) * arc_height)
