extends MeshInstance3D
## Vệt tiếp đất giúp ước lượng độ cao của cú nhảy trong góc nhìn chéo.
## Chỉ chiếu xuống mặt sàn gần nhất, kể cả khi tắt bóng đổ của mặt trời.
const MAX_DROP := 5.0
var tint := StandardMaterial3D.new()
var ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 0.46
	disc.bottom_radius = 0.46
	disc.height = 0.003
	disc.radial_segments = 12
	mesh = disc
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_override = tint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ray.collision_mask = 1
	hide()


## Tia bắt đầu ngay trên đế giày để không chọn nhầm tán lá phía trên.
## Càng xa mặt đất, vệt càng nhỏ và mờ. Không chiếu xuống lòng sông sâu.
func track(feet: Vector3, water_height: float) -> void:
	ray.from = feet + Vector3.UP*0.08
	ray.to = feet + Vector3.DOWN*MAX_DROP
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	visible = not hit.is_empty() and hit.position.y >= water_height and hit.normal.y > 0.95
	if not visible: return
	var fade := clampf((feet.y-hit.position.y)/MAX_DROP,0.0,1.0)
	global_position = hit.position + Vector3.UP*0.012
	scale = Vector3.ONE*(1.0 - 0.55*fade)
	tint.albedo_color = Color(0.07,0.045,0.025,0.34*(1.0-fade))
