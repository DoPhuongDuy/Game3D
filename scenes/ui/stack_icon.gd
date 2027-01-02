extends RefCounted
## Vẽ một ô kho bất kỳ: khối thành hình lập phương nhỏ, đồ thành biểu tượng
## pixel. Dùng chung cho thanh công cụ và màn kho.
const Items = preload("res://scripts/inventory/items.gd")
const Cube = preload("res://scenes/ui/block_icon.gd")
const Sprite = preload("res://scenes/ui/item_icon.gd")


## center là tâm ô, size là cạnh ô tính bằng pixel.
static func paint(canvas: Control, item: int, center: Vector2, size: float, library = null) -> void:
	if Items.DB.GOODS.has(item):
		Sprite.paint(canvas,Items.DB.GOODS[item].icon,center,maxi(1,roundi(size/18.0)))
	elif Items.is_block(item):
		var factor := size/48.0
		Cube.paint(canvas,center-Vector2(0,14.5*factor),item,factor)
	elif Items.Furniture.kind(item)!="":
		var custom: ArrayMesh = library.mesh(item) if library and item>=Items.Furniture.CUSTOM else null
		preload("res://scenes/ui/build_palette.gd").paint(canvas,Items.Furniture.kind(item),center,size*0.88,custom)
		if item>=Items.Furniture.CUSTOM: canvas.draw_circle(center+Vector2(0.34,-0.34)*size,3,Color("ffc259"))
	elif Items.is_gear(item):
		Sprite.paint(canvas,Items.gear(item).sprite,center,maxi(1,roundi(size/20.0)))
