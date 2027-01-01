extends Node3D
## Hình quạt và phép xét trúng sử dụng chung thông số từ lớp Weapon.
## Mục tiêu tương lai chỉ cần tham gia nhóm melee_targets và nhận receive_hit.
const Gear = preload("res://scripts/player/equipment.gd")
var actor: CharacterBody3D
var sector := MeshInstance3D.new()
var mat := StandardMaterial3D.new()


func setup(player: CharacterBody3D) -> void:
	actor=player
	actor.avatar.contact.connect(_on_contact)
	actor.cancelled.connect(sector.hide)
	add_child(sector)
	sector.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	sector.material_override=mat
	sector.hide()


## Vẽ theo hướng ngắm đã chốt khi bắt đầu đánh. Vành ngoài là giới hạn trúng.
func show_arc(weapon: Gear.Weapon, yaw: float) -> void:
	var mesh := ImmediateMesh.new()
	var half := deg_to_rad(weapon.arc)*0.5
	var rim := Color("ffda78")
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 36:
		var a := Vector3.BACK.rotated(Vector3.UP,lerpf(-half,half,i/36.0))*weapon.reach
		var b := Vector3.BACK.rotated(Vector3.UP,lerpf(-half,half,(i+1)/36.0))*weapon.reach
		mesh.surface_set_color(Color(rim,0.04))
		mesh.surface_add_vertex(Vector3.ZERO)
		mesh.surface_set_color(Color(rim,0.27))
		mesh.surface_add_vertex(a)
		mesh.surface_add_vertex(b)
		mesh.surface_set_color(Color("ffefac"))
		for point in [a,b,a*0.974,b,b*0.974,a*0.974]: mesh.surface_add_vertex(point)
	mesh.surface_end()
	sector.mesh=mesh
	sector.position.y=0.045
	sector.rotation.y=yaw
	sector.show()


func _process(_dt: float) -> void:
	if sector.visible:
		var phase: float = actor.avatar.action.progress
		mat.albedo_color=Color(1,1,1,1.0-smoothstep(0.55,0.92,phase))
		if phase>=0.92: sector.hide()


## Bia không cản người và tia đào. Dò riêng phần thân chiếu trên màn hình
## để khi bấm đúng bia, hướng đánh không lệch sang ô đất phía sau bia.
func aim_target(camera: Camera3D, pixel: Vector2) -> bool:
	var nearest := INF
	var target: Node3D
	for candidate in get_tree().get_nodes_in_group("melee_targets"):
		if not candidate is Node3D or candidate==actor or candidate.is_queued_for_deletion(): continue
		var center: Vector3=candidate.global_position+Vector3.UP
		if camera.is_position_behind(center): continue
		var screen:=camera.unproject_position(center)
		var radius:=screen.distance_to(camera.unproject_position(center+camera.global_basis.x*0.55))
		var dist:=screen.distance_to(pixel)
		if dist<radius and dist<nearest:
			nearest=dist
			target=candidate
	if not target: return false
	var offset:=target.global_position-actor.global_position
	actor.attack(atan2(offset.x,offset.z))
	return true


## Chỉ tính một lần ở nhịp va chạm. Gốc mục tiêu đặt ở chân như nhân vật.
## Tia lớp địa hình chặn đòn xuyên vách, ngay cả khi đỉnh vách thấp hơn camera.
func _on_contact(hand: String) -> void:
	var weapon := Gear.weapon(hand)
	if not weapon or actor.hand()!=hand: return
	var origin := actor.global_position+Vector3.UP
	for target in get_tree().get_nodes_in_group("melee_targets"):
		if not target is Node3D or target==actor or target.is_queued_for_deletion(): continue
		if not target.has_method("receive_hit"): continue
		var offset: Vector3 = target.global_position-actor.global_position
		if not weapon.contains(offset,actor.avatar.action.aim): continue
		var ray := PhysicsRayQueryParameters3D.create(origin,origin+offset,1)
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): continue
		target.receive_hit(actor.stats.attack,actor)
