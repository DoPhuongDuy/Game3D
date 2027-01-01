extends "res://scripts/interaction/interactable.gd"
## Đèn bọc quanh ô gỗ trên cọc cầu. Giữ nguyên ID, va chạm và bản lưu cũ.
## Trạng thái sáng/tắt thuộc về từng đèn và chỉ tồn tại trong phiên chơi.
const World = preload("res://scripts/world/the_gioi_lon.gd")
var anchor: Vector3i
var bank: String
var lit := false
var glass := StandardMaterial3D.new()
var light := OmniLight3D.new()


func _init(cell: Vector3i, label: String) -> void:
	anchor = cell
	bank = label
	position = Vector3(cell) + Vector3.ONE * 0.5


## Các dải đồng và khung gỗ bao quanh bốn mặt kính. Chỉ dùng một đèn
## không đổ bóng, đặt ngay trên đỉnh trụ để soi ván cầu khi bật.
func _ready() -> void:
	var frame := _color("304646")
	var brass := _color("e89938")
	_box(Vector3.ZERO,Vector3(1.008,0.68,1.008),glass)
	for sign_y in [-1,1]:
		_box(Vector3(0,sign_y*0.415,0),Vector3(1.03,0.18,1.03),frame)
		_box(Vector3(0,sign_y*0.304,0),Vector3(1.035,0.048,1.035),brass)
	for x in [-1,1]:
		for z in [-1,1]:
			_box(Vector3(x*0.46,0,z*0.46),Vector3(0.11,0.65,0.11),frame)
	_box(Vector3(0,0.51,0),Vector3(0.70,0.018,0.70),brass)
	_box(Vector3(0,0.526,0),Vector3(0.53,0.02,0.53),glass)
	light.position.y = 0.86
	light.omni_range = 5.25
	light.light_color = Color("ffb448")
	light.light_energy = 5.0
	add_child(light)
	_refresh()


func _color(hex: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(hex)
	return material


func _box(at: Vector3, dimensions: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = dimensions
	cube.material = material
	part.mesh = cube
	part.position = at
	add_child(part)


## Chỉ hiện khi đúng cọc gỗ đang nạp và phía trên chưa bị xây kín.
func sync(map: World) -> void:
	var column := Vector2i(anchor.x,anchor.z)/World.CHUNK
	visible = map.visible_columns.has(column) and map.get_block(anchor) == World.WOOD and map.get_block(anchor+Vector3i.UP) == World.AIR


func accepts_hit(hit: Dictionary) -> bool:
	if hit.is_empty(): return true
	var point: Vector3 = hit.position - hit.normal * 0.002
	return Vector3i(point.floor()) == anchor


func prompt() -> String:
	return ("Tắt đèn " if lit else "Bật đèn ") + bank


func use() -> void:
	lit = not lit
	_refresh()


func _refresh() -> void:
	glass.albedo_color = Color("ffdd79") if lit else Color("537773")
	glass.emission_enabled = lit
	glass.emission = Color("ffb138")
	glass.emission_energy_multiplier = 2.1
	light.visible = lit
