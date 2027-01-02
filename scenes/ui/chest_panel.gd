extends Control
## Hai lưới chung một giao dịch. Trái chuyển cả chồng, phải chuyển một món.
const Items = preload("res://scripts/inventory/items.gd")
const Icon = preload("res://scenes/ui/stack_icon.gd")
const Store = preload("res://scripts/save/inventory_store.gd")
var host
var store: Store
var uid: int
var notice := ""
var hover := -1

## Nhận ID rương do Builder kiểm tra tầm với. Thế giới tạm dừng nên vị trí không đổi.
func build(page) -> void:
	host = page
	store = page.valley.tool.storage
	page._panel(Rect2(0,0,1280,720),Color("092729cc"),0)
	page._panel(Rect2(160,30,960,660),page.PAPER,22)
	page._text("Rương gỗ",205,55,30)
	page._button("CloseItems","Esc   Đóng",905,49,163,page.close_items)
	page._text("Trái  Chuyển cả chồng     ·     Phải  Chuyển một món",404,70,16)
	page._text("TÚI VÀ THANH NHANH",207,290,16)
	position = Vector2(202,115)
	size = Vector2(880,546)
	page.ui.add_child(self)
	mouse_exited.connect(clear_hover)

## Bỏ tên và viền chọn khi chuột rời lưới.
func clear_hover() -> void:
	hover = -1
	queue_redraw()

## 18 ô đầu thuộc rương. Bên dưới hiện túi, hàng cuối là thanh nhanh.
func cell(i: int) -> Rect2:
	var y := i/9*78 if i<18 else 210+(i-18)/9*76
	return Rect2(i%9*98,y,88,68)

## Đổi vị trí hiển thị thành chỉ số thật trong Backpack.
func bag_index(i: int) -> int:
	return (i-18+Store.Bag.BAR)%Store.Bag.PACK

## Dò ô dưới chuột rồi chuyển nguyên tử, giữ nguyên cả hai kho khi thiếu chỗ.
func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse: return
	hover = -1
	for i in 54:
		if cell(i).has_point(event.position):
			hover = i
			break
	queue_redraw()
	if hover<0 or not event is InputEventMouseButton or not event.pressed: return
	if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return
	var deposit := hover>=18
	var index := bag_index(hover) if deposit else hover
	var stack: Vector2i = store.bag.slots[index] if deposit else store.cargo.contents(uid)[index]
	if stack.x==0: return
	var count := stack.y if event.button_index==MOUSE_BUTTON_LEFT else 1
	var ok := store.cargo.transfer(store,uid,deposit,index,count)
	notice = ("Đã cất " if deposit else "Đã lấy ")+str(count)+" × "+Items.title(stack.x) if ok else "Không đủ chỗ hoặc kho bị khóa"

## Vẽ biểu tượng và số lượng từ dữ liệu đã xác nhận.
func _draw() -> void:
	var slots := store.cargo.contents(uid)
	var title := ""
	for i in 54:
		var stack: Vector2i = slots[i] if i<18 else store.bag.slots[bag_index(i)]
		var rect := cell(i)
		draw_style_box(host._box(host.HONEY if i==hover else Color("2c5b55") if i<18 else host.INK,10),rect)
		if stack.x==0: continue
		if i==hover: title = Items.title(stack.x)
		Icon.paint(self,stack.x,rect.get_center(),46,store.furniture)
		if stack.y>1: draw_string(host.bold,rect.end-Vector2(27,6),str(stack.y),HORIZONTAL_ALIGNMENT_LEFT,-1,15,host.INK if i==hover else host.PAPER)
	draw_string(host.bold,Vector2(5,539),notice+"     "+title,HORIZONTAL_ALIGNMENT_LEFT,-1,17,host.INK)
