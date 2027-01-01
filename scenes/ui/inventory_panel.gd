extends Control
## Màn kho kiểu Minecraft, chạy khi thế giới tạm dừng. Bên trái là nhân vật
## với các ô đeo, bên phải là 27 ô chứa và 9 ô thanh công cụ. Mọi vật phẩm
## (khối, công cụ, vũ khí, giáp, trang sức) nằm chung trong các ô này.
## Kéo thả để chuyển, gộp hoặc tráo: chuột trái kéo cả chồng, chuột phải
## kéo một vật. Vật chỉ rời ô nguồn khi thả và lưu xong, nên đóng kho giữa
## chừng không làm mất gì.
const Bag = preload("res://scripts/inventory/backpack.gd")
const Items = preload("res://scripts/inventory/items.gd")
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")
const Stack = preload("res://scenes/ui/stack_icon.gd")
const Tool = preload("res://scripts/voxel/block_tool.gd")
const Gear = preload("res://scripts/player/equipment.gd")
const INK := Color("12393b")
const PAPER := Color("fff9e9")
const GOLD := Color("ffca63")
const MINT := Color("bce6d2")
## Ba ô bên trái nhân vật, bốn ô trang sức bên phải. Tay chính là ô đang
## chọn trên thanh công cụ nên không có ô riêng.
const SOCKETS := ["head","chest","off","neck","ears","wrist","finger"]
const LEFT := 3
const CLOSE := Rect2(1086,72,113,42)
const PITCH := 76
const SIDE := 68
signal closed
var tool: Tool
var bag: Bag
var font := SystemFont.new()
var stage := preload("res://scenes/ui/portrait_stage.gd").new()
## Ô đang bị kéo, -1 khi không kéo. drag_one: kéo bằng chuột phải, chỉ 1 vật.
var drag := -1
var drag_one := false
var mouse := Vector2.ZERO
var hover := -1
var hover_close := false
var message := ""


func _ready() -> void:
	size=Vector2(1280,720)
	bag=tool.bag
	font.font_names=PackedStringArray(["Segoe UI","Arial"])
	font.font_weight=700
	add_child(stage)
	stage.position=Vector2(158,170)
	stage.size=Vector2(248,300)
	stage.show_profile(tool.player.avatar.profile)


## Ô thường: 0–8 là thanh công cụ ở hàng dưới, 9–35 là ba hàng ô chứa.
func _cell(i: int) -> Rect2:
	if i<Bag.BAR: return Rect2(530+i*PITCH,420,SIDE,SIDE)
	var k := i-Bag.BAR
	return Rect2(530+(k%9)*PITCH,160+(k/9)*PITCH,SIDE,SIDE)


func _socket(i: int) -> Rect2:
	var row := i if i<LEFT else i-LEFT
	return Rect2(86 if i<LEFT else 410,134+row*101,68,68)


func _socket_index(i: int) -> int:
	return Bag.socket(SOCKETS[i])


## Vị trí con trỏ thành chỉ số ô kho, -1 nếu không trúng ô nào.
func _at(point: Vector2) -> int:
	for i in SOCKETS.size():
		if _socket(i).has_point(point): return _socket_index(i)
	for i in Bag.PACK:
		if _cell(i).has_point(point): return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		mouse=event.position
		hover=_at(mouse)
		hover_close=CLOSE.has_point(mouse)
		mouse_default_cursor_shape=CURSOR_DRAG if drag>=0 else (CURSOR_POINTING_HAND if hover>=0 or hover_close else CURSOR_ARROW)
		queue_redraw()
	if not event is InputEventMouseButton: return
	if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return
	accept_event()
	if event.pressed: _press(event)
	else: _release()


func _press(event: InputEventMouseButton) -> void:
	message=""
	if drag>=0: return
	if hover_close and event.button_index==MOUSE_BUTTON_LEFT:
		closed.emit()
		return
	if hover<0 or bag.slots[hover].x==0 or tool.storage.locked: return
	if event.shift_pressed and event.button_index==MOUSE_BUTTON_LEFT:
		quick(hover)
		return
	drag=hover
	drag_one=event.button_index==MOUSE_BUTTON_RIGHT


## Thả lên ô khác thì chuyển, gộp hoặc tráo. Thả ra ngoài hay về chỗ cũ thì
## vật nằm yên ở ô nguồn.
func _release() -> void:
	if drag<0: return
	var from := drag
	drag=-1
	if hover>=0 and hover!=from:
		var items := bag.move_stack(from,hover,drag_one)
		if items.is_empty(): message=_refuse(from,hover)
		else: _apply(items)
	_refresh()


## Phím số đưa món dưới con trỏ lên ô đó của thanh công cụ. Không trỏ vào
## món nào thì chỉ đổi ô tay chính. V đổi đồ giữa hai tay.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if Settings.is_key(event,"swap"):
		if tool.player.swap_hands(): _refresh()
		get_viewport().set_input_as_handled()
		return
	var i := int(event.keycode)-int(KEY_1)
	if i<0 or i>=Bag.BAR: return
	var from := drag if drag>=0 else hover
	if from>=0 and from!=i and bag.slots[from].x!=0: _apply(bag.move_stack(from,i,false))
	else: tool.storage.select(i)
	drag=-1
	_refresh()
	get_viewport().set_input_as_handled()


## Shift + bấm như Minecraft: đồ mặc được thì mặc, đang đeo thì tháo, còn
## lại chuyển qua lại giữa thanh công cụ và ô chứa.
func quick(i: int) -> void:
	if tool.storage.locked or bag.slots[i].x==0: return
	drag=-1
	message=""
	var items: Array = []
	var place := Bag.place_of(i)
	if place!="": items=bag.take_off(place)
	else:
		var wear := Items.socket(bag.slots[i].x)
		if wear!="" and wear!="main" and wear!="off": items=bag.wear(i)
		else:
			var span := range(Bag.BAR,Bag.PACK) if i<Bag.BAR else range(0,Bag.BAR)
			for j in span:
				items=bag.move_stack(i,j,false)
				if not items.is_empty(): break
	if items.is_empty(): message="Không còn chỗ trống phù hợp."
	else: _apply(items)
	_refresh()


func _apply(items: Array) -> bool:
	if items.is_empty(): return false
	if tool.player.avatar.swing_time>0:
		message="Đợi thu tay xong rồi đổi đồ."
		return false
	if not tool.storage.rearrange(items):
		message="Không lưu được kho. Đã giữ nguyên vị trí."
		return false
	return true


func _refuse(from: int, to: int) -> String:
	var place := Bag.place_of(to)
	if place!="" and not Items.fits(bag.slots[from].x,place): return "Ô %s không nhận món này." % _name(place).to_lower()
	return "Ô đã đầy hoặc không cùng loại."


func _refresh() -> void:
	stage.show_profile(tool.player.avatar.profile)
	queue_redraw()


static func _name(place: String) -> String:
	return Gear.SLOTS[place][0] if Gear.SLOTS.has(place) else place


func _box(rect: Rect2, color: Color, radius := 12) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color=color
	box.set_corner_radius_all(radius)
	draw_style_box(box,rect)


func _label(value: String, x: float, y: float, px: int, tint := PAPER) -> void:
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)


func _center(value: String, x: float, y: float, px: int, tint := PAPER) -> void:
	var width := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	_label(value,x-width*0.5,y,px,tint)


func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color(0.03,0.11,0.14,0.60))
	_box(Rect2(45,40,1190,640),INK,28)
	_box(Rect2(63,58,438,604),Color("215150"),20)
	_draw_character()
	_label("Kho đồ",530,105,34)
	_box(CLOSE,GOLD if hover_close else PAPER)
	_center("Đóng",1142,100,17,INK)
	for i in Bag.PACK:
		_draw_cell(_cell(i),i,str(i+1) if i<Bag.BAR else "")
	_footer()
	# Vật đang kéo đi theo con trỏ, vẽ sau cùng để nằm trên mọi ô.
	if drag>=0:
		var stack: Vector2i = bag.slots[drag]
		Stack.paint(self,stack.x,mouse,52)
		var count := 1 if drag_one else stack.y
		if count>1: _label(str(count),mouse.x+8,mouse.y+26,15)


## Ô đeo ở hai bên nhân vật.
func _draw_character() -> void:
	for i in SOCKETS.size():
		var index := _socket_index(i)
		var r := _socket(i)
		_draw_cell(r,index,"")
		_center(_name(SOCKETS[i]),r.get_center().x,r.end.y+18,14,GOLD if hover==index else MINT)
	var stats := tool.player.stats
	var data := [["Công",stats.attack],["Giáp",stats.armor],["Máu",stats.max_hp],["Thể lực",stats.max_stamina]]
	_box(Rect2(84,551,396,89),Color("153e40"))
	for i in 4:
		var x:=135+i*98
		_center(data[i][0],x,581,15,MINT)
		_center(str(data[i][1]),x,619,25,GOLD)


func _draw_cell(r: Rect2, index: int, tag: String) -> void:
	var stack: Vector2i = bag.slots[index]
	var lifted := index==drag
	var edge := GOLD if lifted else (PAPER if index==hover and drag>=0 else (MINT if index==bag.selected else Color("2d5c58")))
	_box(r,edge,10)
	var fill := "456d63" if lifted else ("285753" if index<Bag.BAR else "1c4446")
	_box(r.grow(-3),Color(fill),8)
	if tag!="": _label(tag,r.position.x+7,r.position.y+17,12,GOLD)
	# Kéo cả chồng thì ô nguồn trông như đã trống, kéo một vật thì bớt một.
	var left := stack.y-(1 if drag_one else stack.y) if lifted else stack.y
	if stack.x and left>0: Stack.paint(self,stack.x,r.get_center()+Vector2(0,2),r.size.x*0.66)
	if left>1: _label(str(left),r.end.x-27,r.end.y-8,15)


## Tên và chỉ số của món dưới con trỏ, như khung gợi ý của Minecraft.
func _footer() -> void:
	if message!="":
		_label(message,530,540,19,GOLD)
		return
	var focus := hover if hover>=0 else drag
	if focus<0: return
	var stack: Vector2i = bag.slots[focus]
	if stack.x==0: return
	var title := Items.title(stack.x)
	var detail := ""
	if Items.is_block(stack.x):
		title+="    ·    %d / %d" % [stack.y,Items.limit(stack.x)]
		if not Blocks.find(stack.x).breakable: title+="    ·    Khóa đập"
	elif Items.is_gear(stack.x):
		var item := Items.gear(stack.x)
		detail=item.description()
		var weapon := Gear.weapon(item.id)
		if weapon: detail+="   ·   tầm %s ô" % str(weapon.reach).replace(".",",")
	if tool.storage.locked: title="Lỗi đọc kho. Đã khóa thay đổi để bảo vệ bản lưu."
	_label(title,530,540,19,GOLD)
	if detail!="": _label(detail,530,568,15,PAPER)
