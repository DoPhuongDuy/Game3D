extends RefCounted
## Tái sử dụng màu của biểu tượng kho cho đồ trên tay và đồ rơi.
const Items = preload("res://scripts/inventory/items.gd")
const Sprite = preload("res://scenes/ui/item_icon.gd")
const Model = preload("res://scripts/building/furniture_mesh.gd")
static var cache := {}

## Ghép các điểm cùng màu thành dải ngang. Trả lưới dùng chung hoặc null cho khối và nội thất.
static func icon(id: int) -> ArrayMesh:
	if cache.has(id): return cache[id]
	var rows: Array
	if Items.is_gear(id): rows = Items.gear(id).sprite
	elif Items.DB.GOODS.has(id): rows = Items.DB.GOODS[id].icon
	else: return null
	var model := Model.new()
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x<row.length():
			var start := x
			var code := row[x]
			while x<row.length() and row[x]==code: x+=1
			if code!=".": model.box(start,7+rows.size()*0.5-y,7,x-start,1,2,Sprite.COLORS[code])
	cache[id] = model.finish()
	return cache[id]

## Trang bị đã có mô hình trên nhân vật. Chỉ cấp thêm hình cho nguyên liệu và nội thất.
static func held(library, id: int) -> ArrayMesh:
	return icon(id) if Items.DB.GOODS.has(id) else library.mesh(id)
