extends Control
## Giao diện chỉ đọc thống kê từ vùng thực. Không tính lại block bằng cách duyệt mảng.
## Thanh công cụ 9 ô như Minecraft, ô tay phụ nằm bên trái.
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")
const Motion = preload("res://scripts/player/locomotion.gd")
const Bag = preload("res://scripts/inventory/backpack.gd")
const Items = preload("res://scripts/inventory/items.gd")
const Stack = preload("res://scenes/ui/stack_icon.gd")
const Modes = preload("res://scripts/modes/modes.gd")
const INK := Color("173f3d")
const PAPER := Color("fffaf0")
const GOLD := Color("ffca62")
const CELL := 53
const OFF_GAP := 63
const WIDTH := OFF_GAP + Bag.BAR*CELL - 6
## Tên món vừa cầm hiện trên thanh rồi mờ dần, như Minecraft.
const NAME_TIME := 2.0
var name_left := 0.0
var last_held := -1
var valley
var font := SystemFont.new()
var hint := ""
var time_left := 0.0
var start := 0


func _ready() -> void:
	# Chỉ thanh công cụ nhận chuột. Nhấp vào thanh không được đào nhầm đất phía sau.
	start = 640 - WIDTH/2
	position = Vector2(start-10,622)
	size = Vector2(WIDTH+20,78)
	mouse_filter = MOUSE_FILTER_STOP
	font.font_names = PackedStringArray(["Segoe UI","Arial"])
	font.font_weight = 700


## Mỗi ô rộng 53 px tính cả lề. Quy đổi vị trí trong thanh về số ô.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var index := floori((event.position.x-10.0-OFF_GAP)/CELL)
		if index >= 0 and index < Bag.BAR:
			valley.tool.slot = index+1
		accept_event()


func message(text: String) -> void:
	hint = text
	time_left = 2.5


func _process(delta: float) -> void:
	time_left = maxf(time_left-delta,0.0)
	name_left = maxf(name_left-delta,0.0)
	queue_redraw()


func _plate(rect: Rect2, fill: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)


func _label(text: String, at: Vector2, px: int, color: Color) -> void:
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)


## Dấu thoi trên vật tương tác hoặc trên người khi xem toàn cảnh.
## Tọa độ vẽ lấy từ cùng camera đang hiển thị, kể cả lúc xoay và zoom.
func _marker(point: Vector3, color: Color) -> void:
	var p: Vector2 = valley.camera.unproject_position(point) - Vector2(0,15)
	for half in [10,6]:
		var corners := PackedVector2Array([p+Vector2.UP*half,p+Vector2.RIGHT*half,
			p+Vector2.DOWN*half,p+Vector2.LEFT*half])
		draw_colored_polygon(corners,INK if half==10 else color)


func _interaction_prompt() -> void:
	var target = valley.interaction.current
	if valley.camera.wide:
		_marker(valley.player.avatar.global_position+Vector3.UP*2.0,GOLD)
	elif is_instance_valid(target):
		_marker(target.global_position+Vector3.UP*0.6,GOLD)
	# Dấu thoi vàng đánh dấu vật dùng được bằng chuột phải, không có ô gợi ý phím.
	if time_left<=0 and valley.ground and valley.ground.prompt!="":
		_plate(Rect2(450,534,380,38),INK,12)
		_label(valley.ground.prompt,Vector2(468,559),17,GOLD)
	if time_left > 0:
		var w := font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+36
		var y := 534
		_plate(Rect2((1280-w)/2,y,w,40),INK,12)
		_label(hint,Vector2((1280-w)/2+18,y+26),17,GOLD)


const Icon = preload("res://scenes/ui/block_icon.gd")


func _draw() -> void:
	if not is_instance_valid(valley): return
	# Dùng cùng hệ tọa độ 1280 × 720 cho các nhãn góc trên và thanh dưới.
	draw_set_transform(-position)
	var view = valley.view
	var feet: Vector3 = valley.player.position
	# Nền tối giúp đọc số liệu khi zoom vào khu vực cây hoặc nước.
	_plate(Rect2(28,25,295,79),INK,15)
	# Tên vùng lấy từ cùng bảng mã với bản đồ P, kể cả khi bơi giữa hai đảo.
	var atlas = valley.map.terrain.atlas
	var place: String = atlas.NAMES[atlas.region(floori(feet.x),floori(feet.z))] if atlas else "Bến Thông"
	_label(place,Vector2(47,57),21,PAPER)
	_label("X %d   Z %d" % [floori(feet.x),floori(feet.z)],Vector2(179,55),15,GOLD)
	var loading: bool = view.batch != null or view.radius != view.requested_radius
	var counts := "%d vùng  ·  %d chunk  ·  %s" % [view.active.size(),view.chunks.size(),"Đang nạp" if loading else "Đã nạp"]
	if atlas:
		var data: Vector2i = atlas.sample(floori(feet.x),floori(feet.z))
		counts = "%s   ·   %s" % [atlas.Biomes.NAMES[data.x],"Đang nạp" if loading else "Đã nạp"]
	_label(counts,Vector2(47,85),15,Color("beedd0"))
	if not valley.camera.wide:
		var state: String = Motion.NAMES[valley.player.state]
		var stats = valley.player.stats
		_plate(Rect2(28,112,295,95),INK,13)
		if valley.player.avatar.swing_time>0: state = valley.player.avatar.action.title
		_label(state,Vector2(46,137),16,PAPER)
		_label("Y  %d" % roundi(feet.y),Vector2(252,137),16,GOLD)
		# Chế độ không có máu và thể lực thì chỉ ghi tên chế độ như Minecraft.
		var mode = Modes.current()
		if not mode.shows_bars():
			_label("Chế độ "+mode.title(),Vector2(46,165),15,GOLD)
			if valley.player.flying: _label("Đang bay",Vector2(46,190),14,Color("beedd0"))
		else:
			_meter("Máu",stats.hp,stats.max_hp,149,Color("ff806d"))
			_meter("Thể lực",int(stats.stamina),stats.max_stamina,175,Color("76dfb3"))
			if Modes.current() != Modes.at(Modes.SURVIVAL): _label(mode.title(),Vector2(190,137),14,Color("beedd0"))
	if valley.camera.first_person: _crosshair()
	_interaction_prompt()
	# Vẫn hiện thanh nhanh khi cầm đồ xây và gợi ý thao tác đặt.
	# Giữ thông tin nhà sau khi bỏ bảng xây, đồng thời báo lý do bóng đỏ.
	var build = valley.builder
	if not build.housing.houses.is_empty():
		var nearest: Dictionary = build.housing.houses.values()[0]
		for home in build.housing.houses.values():
			if Vector3(home.door).distance_to(valley.player.position)<Vector3(nearest.door).distance_to(valley.player.position): nearest = home
		if Vector3(nearest.door).distance_to(valley.player.position)<16:
			_plate(Rect2(421,32,438,36),INK,12)
			_label("%s   ·   %d ô sàn   ·   %d nội thất   ·   %d/3" % [nearest.id,nearest.area,nearest.furniture,nearest.quality],Vector2(442,56),16,PAPER)
	if valley.builder.kind!="":
		var tip := "F  Xoay   ·   Phải  Đặt   ·   M  Dời   ·   Trái  Tháo"
		if valley.builder.moving: tip = "F  Xoay   ·   Phải  Đặt   ·   Esc  Hủy dời"
		if build.ghost.visible and build.status!="": tip = build.status+"   ·   F  Xoay   ·   Phải  Đặt"
		_plate(Rect2(420,484,440,34),INK,12)
		_label(tip,Vector2(440,507),16,GOLD)
	# Thanh công cụ, ô tay phụ và chỉ dẫn nằm cùng một dải để chừa chỗ cho địa hình.
	var bag = valley.tool.bag
	_plate(Rect2(start-10,622,WIDTH+20,78),INK,18)
	_slot(Rect2(start,633,47,56),bag.at("off"),bag.slots[Bag.socket("off")].y,"",false)
	for i in Bag.BAR:
		var stack: Vector2i = bag.slots[i]
		_slot(Rect2(start+OFF_GAP+i*CELL,633,47,56),stack.x,stack.y,str(i+1),i==bag.selected)
	_held_name(bag)


## Một ô của thanh: nền sáng khi đang chọn, số phím ở góc, số lượng ở đáy.
func _slot(rect: Rect2, item: int, count: int, tag: String, active: bool) -> void:
	_plate(rect,GOLD if active else Color("2c5551"),9)
	_label(tag,rect.position+Vector2(5,16),13,INK if active else PAPER)
	Stack.paint(self,item,rect.get_center()+Vector2(0,2),38,valley.tool.storage.furniture)
	if count>1: _label(str(count),rect.position+Vector2(25,51),13,INK if active else PAPER)


## Độ dài theo phần trăm, số bên phải là điểm thực kể cả phần trang sức cộng.
func _meter(title:String, value:int, maximum:int, y:int, tint:Color) -> void:
	_label(title,Vector2(46,y+13),14,PAPER)
	_plate(Rect2(112,y+3,119,10),Color("385a59"),5)
	if value>0: _plate(Rect2(112,y+3,119.0*value/maximum,10),tint,5)
	_label("%d/%d" % [value,maximum],Vector2(240,y+13),14,PAPER)


func _held_name(bag) -> void:
	var held: int = bag.held()
	if held != last_held:
		last_held = held
		name_left = NAME_TIME if held else 0.0
	if name_left <= 0.0: return
	var text := Items.title(held)
	if Items.is_block(held) and not Blocks.find(held).breakable: text += "  ·  khóa đập"
	var alpha := clampf(name_left/0.5,0.0,1.0)
	var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	_label(text,Vector2(640-w/2,608),17,Color(PAPER,alpha))


## Tâm ngắm giữa màn hình ở góc nhìn thứ nhất, viền tối để thấy trên nền sáng.
func _crosshair() -> void:
	var c := Vector2(640,360)
	for pass_index in 2:
		var width := 4.0 if pass_index==0 else 2.0
		var tint := Color(0,0,0,0.55) if pass_index==0 else PAPER
		draw_line(c-Vector2(10,0),c+Vector2(10,0),tint,width)
		draw_line(c-Vector2(0,10),c+Vector2(0,10),tint,width)
