extends RefCounted
## Vẽ một ô kho bất kỳ: khối thành hình lập phương nhỏ, đồ thành biểu tượng
## pixel. Dùng chung cho thanh công cụ và màn kho.
const Items = preload("res://scripts/inventory/items.gd")
const Cube = preload("res://scenes/ui/block_icon.gd")
const Sprite = preload("res://scenes/ui/item_icon.gd")


## center là tâm ô, size là cạnh ô tính bằng pixel.
static func paint(canvas: Control, item: int, center: Vector2, size: float) -> void:
	if Items.is_block(item):
		var factor := size/48.0
		Cube.paint(canvas,center-Vector2(0,14.5*factor),item,factor)
	elif Items.is_gear(item):
		Sprite.paint(canvas,Items.gear(item).sprite,center,maxi(1,roundi(size/20.0)))
