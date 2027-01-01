extends RefCounted
## Cùng một biểu tượng trong kho và thanh nhanh. Lấy màu từ từng loại khối.
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")


static func paint(canvas: Control, p: Vector2, id: int, factor := 1.0) -> void:
	if id==0: return
	var block := Blocks.find(id)
	var top := block.face_color(Vector3i.UP)
	var side := block.face_color(Vector3i.RIGHT)
	var x := Vector2(13,7)*factor
	var z := Vector2(-13,7)*factor
	var h := Vector2(0,15)*factor
	canvas.draw_colored_polygon(PackedVector2Array([p,p+x,p+x+z,p+z]),top.lightened(0.12))
	canvas.draw_colored_polygon(PackedVector2Array([p+z,p+x+z,p+x+z+h,p+z+h]),side)
	canvas.draw_colored_polygon(PackedVector2Array([p+x,p+x+z,p+x+z+h,p+x+h]),side.darkened(0.28))
