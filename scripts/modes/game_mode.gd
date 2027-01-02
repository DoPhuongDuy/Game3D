extends RefCounted
## Một chế độ chơi ghép từ ba bộ luật: xây dựng, cơ thể và di chuyển. Các
## chế độ khác nhau chỉ ở cách ghép (xem modes.gd), không cần lớp con. Người
## chơi, công cụ khối, HUD và thế giới hỏi chế độ hiện tại qua các hàm dưới.
const Build = preload("res://scripts/modes/build_rules.gd")
const Body = preload("res://scripts/modes/body_rules.gd")
const Move = preload("res://scripts/modes/move_rules.gd")
var name := ""
var build: Build
var body: Body
var move: Move


func _init(title_text: String, build_rules: Build, body_rules: Body, move_rules: Move) -> void:
	name = title_text
	build = build_rules
	body = body_rules
	move = move_rules


func title() -> String: return name
func edits_blocks() -> bool: return build.edits
func ignores_locks() -> bool: return build.ignores_locks
func uses_items() -> bool: return build.uses_items
func instant_break() -> bool: return build.instant
func takes_damage() -> bool: return body.damage
func uses_stamina() -> bool: return body.stamina
func shows_body() -> bool: return body.visible
func shows_bars() -> bool: return body.bars
func can_attack() -> bool: return body.attacks
func uses_objects() -> bool: return body.uses_objects
func can_fly() -> bool: return move.fly
func always_flying() -> bool: return move.always_fly
func collides() -> bool: return move.collide
func fly_speed() -> float: return move.fly_speed
## Sửa khối mà không tốn vật phẩm thì kho mở thêm bảng lấy mọi món, như Sáng tạo.
func has_catalog() -> bool: return build.edits and not build.uses_items


## Lời nhắc khi thử làm việc chế độ này không cho.
func refusal() -> String:
	return "Chế độ %s không cho làm việc này" % name
