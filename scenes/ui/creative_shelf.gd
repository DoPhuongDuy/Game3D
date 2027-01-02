extends RefCounted
## Bảng Sáng tạo của màn kho: lưới chứa mọi vật phẩm trong trò chơi, lấy vô
## hạn như Minecraft. Danh sách đọc từ Items.catalog(), tức là từ sổ đăng ký
## khối (Blocks.TYPES) và đồ (Equipment.TYPES). Thêm khối hay đồ mới vào sổ
## là bảng tự có, không phải sửa file này.
## Màn kho ghép thành phần này vào khi chế độ hiện tại có bảng Sáng tạo.
const Items = preload("res://scripts/inventory/items.gd")
const Stack = preload("res://scenes/ui/stack_icon.gd")
const COLUMNS := 9
const ROWS := 4
const PITCH := Vector2(76,68)
const SIDE := 60
## Vùng của bảng, cũng là chỗ thả món để vứt.
const AREA := Rect2(526,124,690,276)
const ORIGIN := Vector2(534,128)
var items: Array[int] = Items.catalog()
var scroll := 0


## Ô thứ k đang hiện, căn giữa theo cột của thanh công cụ.
func cell(k: int) -> Rect2:
	return Rect2(ORIGIN+Vector2(k%COLUMNS,k/COLUMNS)*PITCH,Vector2(SIDE,SIDE))


## Chỉ số trong danh mục của món dưới con trỏ, -1 nếu không trúng.
func at(point: Vector2) -> int:
	for k in ROWS*COLUMNS:
		var i := scroll*COLUMNS+k
		if i<items.size() and cell(k).has_point(point): return i
	return -1


func item(i: int) -> int:
	return items[i] if i>=0 and i<items.size() else 0


func max_scroll() -> int:
	return maxi(0,ceili(items.size()/float(COLUMNS))-ROWS)


## Cuộn theo hàng. step dương là xuống.
func wheel(step: int) -> void:
	scroll=clampi(scroll+step,0,max_scroll())


## trash: đang kéo món của kho ngang qua bảng, tô đỏ để báo thả là vứt.
func draw(panel: Control, hover: int, trash: bool) -> void:
	panel._box(AREA,Color("3a2a22") if trash else Color("153e40"),14)
	for k in ROWS*COLUMNS:
		var i := scroll*COLUMNS+k
		var r := cell(k)
		var hot := i==hover
		panel._box(r,panel.GOLD if hot else Color("2d5c58"),9)
		panel._box(r.grow(-3),Color("285753") if hot else Color("1c4446"),7)
		if i<items.size(): Stack.paint(panel,items[i],r.get_center()+Vector2(0,2),r.size.x*0.66)
	if max_scroll()>0:
		var track := Rect2(1208,ORIGIN.y,6,ROWS*PITCH.y-8)
		panel._box(track,Color("2d5c58"),3)
		var knob := track.size.y*ROWS/ceilf(items.size()/float(COLUMNS))
		var top := track.position.y+(track.size.y-knob)*scroll/max_scroll()
		panel._box(Rect2(track.position.x,top,6,knob),panel.MINT,3)
