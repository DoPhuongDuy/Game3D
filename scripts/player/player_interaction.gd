extends Node
## Tìm vật gần nhất trong tầm với và cùng đường nhìn. Chỉ đối tượng đang
## hiện trong thế giới mới được chọn, không bấm xuyên vách hay qua menu.
const Target = preload("res://scripts/interaction/interactable.gd")
const Player = preload("res://scripts/player/player.gd")
const Rig = preload("res://scripts/rendering/iso_camera.gd")
var actor: Player
var camera: Rig
var targets: Array[Target] = []
var current: Target
var pending := false


func setup(player: Player, rig: Rig) -> void:
	actor = player
	camera = rig
	get_window().focus_exited.connect(cancel)


func cancel() -> void:
	pending = false
	current = null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F and event.pressed and not event.echo:
		pending = not camera.dragging
		get_viewport().set_input_as_handled()


## Tia đi từ ngang ngực đến vật. Lớp 1 chỉ có địa hình, bỏ qua thân người.
func nearest() -> Target:
	var origin := actor.global_position + Vector3.UP*1.25
	var best: Target
	var closest := INF
	for item in targets:
		if not is_instance_valid(item) or not item.is_visible_in_tree(): continue
		var distance := origin.distance_squared_to(item.global_position)
		if distance >= closest or not reachable(item): continue
		best = item
		closest = distance
	return best


## Trong tầm với và không bị vách che, dùng chung cho phím F và chuột phải.
func reachable(item: Target) -> bool:
	if not is_instance_valid(item) or not item.is_visible_in_tree(): return false
	var origin := actor.global_position + Vector3.UP*1.25
	if origin.distance_squared_to(item.global_position) > item.reach*item.reach: return false
	var ray := PhysicsRayQueryParameters3D.create(origin,item.global_position,1)
	return item.accepts_hit(actor.get_world_3d().direct_space_state.intersect_ray(ray))


## Vật đang nằm ở ô mà chuột phải trỏ vào, kể cả khi ở ngoài tầm với.
func at_cell(cell: Vector3i) -> Target:
	for item in targets:
		if is_instance_valid(item) and item.is_visible_in_tree() and item.claims(cell):
			return item
	return null


## Kiểm tra lại ở bước vật lý, ngay cả khi block vừa được sửa ở khung trước.
func _physics_process(_delta: float) -> void:
	current = null if camera.dragging else nearest()
	if pending and current:
		current.use()
		actor.avatar.reach()
	pending = false
