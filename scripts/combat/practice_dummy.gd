extends Node3D
## Bia tập dựng tạm. Không có collider, không lưu vào chunk hay chặn người chơi.
const Part = preload("res://scripts/player/model/voxel_part.gd")
var hits := 0
var last_damage := 0
var marker := Label3D.new()
var mesh: MeshInstance3D
var tween: Tween
var distance_label := ""


func _ready() -> void:
	add_to_group("melee_targets")
	mesh=Part.attach(self,"training_target",_draw_dummy)
	mesh.scale=Vector3.ONE/24
	mesh.rotation.y=0.78
	marker.position.y=1.88
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.render_priority=100
	marker.outline_render_priority=99
	marker.no_depth_test=true
	marker.pixel_size=0.0065
	marker.font_size=37
	marker.outline_size=10
	marker.text=distance_label
	add_child(marker)


func _draw_dummy(p: Part) -> void:
	p.b(-6,0,-4,12,2,8,Color("70432e"))
	p.b(-2,2,-2,4,30,4,Color("915438"))
	for i in 6:
		var r := 9-i
		var tint := Color(["603321","d08743","ffdd98","fff1bb","c54d38","992e27"][i])
		p.b(-r,25-r,-3,2*r,2*r,6+i,tint)
	p.b(-2,23,8,4,4,1,Color("ffdb6d"))


## Bia ghi nhận sát thương thực và lắc ngắn, sẵn sàng cho lần thử kế tiếp.
func receive_hit(power: int, _source: Node3D) -> void:
	hits+=1
	last_damage=power
	marker.text="−%d" % power
	marker.modulate=Color("ffd269")
	if tween and tween.is_valid(): tween.kill()
	mesh.rotation.x=-0.22
	tween=create_tween()
	tween.tween_property(mesh,"rotation:x",0.0,0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.53)
	tween.tween_callback(func():
		marker.text=distance_label
		marker.modulate=Color.WHITE)
