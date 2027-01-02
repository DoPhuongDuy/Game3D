extends Control
const Builder = preload("res://scripts/building/builder.gd")
const Materials = preload("res://scripts/building/materials.gd")
const Icon = preload("res://scenes/ui/block_icon.gd")
const INK := Color("143733")
const MINT := Color("8ee6bf")
const WHITE := Color("fff6db")
const GOLD := Color("ffcb66")
const SLOT := 103
var build: Builder
var font := SystemFont.new()
var last := []
var hover := -1

## Định vị bảng trong khung 1280 × 720 của Showcase. Chỉ hiện khi Builder bật.
func _ready() -> void:
	position = Vector2(214,563)
	size = Vector2(852,144)
	font.font_names = PackedStringArray(["Segoe UI","Arial"])
	font.font_weight = 650
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func(): hover = -1)
	hide()

## Chuyển tọa độ chuột thành chỉ số mẫu cho Builder.select, giữ sự kiện trong UI.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		hover = floori((event.position.x-14)/SLOT) if event.position.y>48 else -1
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if hover>=0 and hover<8: build.select(build.index/8*8+hover)
			elif event.position.y<47: build.select(build.index+8)
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: build.select(build.index-1)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: build.select(build.index+1)
		accept_event()

## Theo dõi đầu vào hiển thị và chỉ yêu cầu Godot vẽ lại khi có thay đổi.
func _process(_dt: float) -> void:
	visible = build.enabled
	if not visible: return
	var state := [build.index,build.turn,build.moving,build.status,hover,build.tool.bag.slots,build.housing.houses,build.housing.reason,build.target_id,Builder.Modes.current()]
	if state!=last:
		last = state
		queue_redraw()

## Vẽ nền bo góc theo hình chữ nhật cục bộ của Control.
func _plate(rect: Rect2, color: Color, radius := 10) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

## Vẽ nhãn tiếng Việt, căn giữa nếu nơi gọi truyền độ rộng.
func _text(s: String, x: float, y: float, px: int, c: Color, width := -1) -> void:
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT,width,px,c)

## Đọc phím người chơi đã gán trong Settings để dựng hướng dẫn đúng với cấu hình.
func _key(action: String) -> String:
	return Settings.key_name(Settings.key(action))

## Đọc mẫu, giá, trạng thái xem trước và nhà gần nhất. Chỉ xuất hình lên HUD.
func _draw() -> void:
	var page := build.index/8
	var catalog := Builder.Catalog.LIST
	var spec: Array = catalog[build.kind]
	var cost: int = build.draft.get("stock",build.rules.material(build.kind))
	# Giá và số dư dùng cùng phép tính với Placement để khớp số thật khi đặt.
	var stock := Materials.count(build.tool.bag,cost)
	var label := "%d %s   /   có %d" % [spec[2], Builder.World.Blocks.find(cost).title,stock]
	if not Builder.Modes.current().uses_items(): label = "Sáng tạo  ·  miễn phí"
	if build.moving: label = "Đang dời  ·  phải để hủy"
	_plate(Rect2(0,0,852,144),INK,16)
	_plate(Rect2(14,10,173,30),Color("305650"))
	_text("%s   %s   %d/2" % [_key("build_page"),"Kết cấu" if page==0 else "Nội thất",page+1],14,31,15,WHITE,173)
	_text("%s   ·   %s" % [spec[0] if build.draft.is_empty() else "Đã đục",label],205,31,16,GOLD)
	_text(build.status if build.status!="" else "Có thể đặt",560,31,15,Color("ffada0") if build.status!="" else MINT,270)
	for i in 8:
		# Mỗi trang có tám thẻ. Khối dùng icon kho, vật thể dùng hình chiếu mesh.
		var x := 14+i*SLOT
		var k: String = catalog.keys()[page*8+i]
		var data: Array = catalog[k]
		var selected := k==build.kind
		var fill := GOLD if selected else (Color("bef2d8") if hover==i else Color("e6ebdb"))
		_plate(Rect2(x,48,98,82),fill)
		_text(str(i+1),x+7,67,13,INK)
		if data[3]: Icon.paint(self,Vector2(x+49,56),data[3],1.43)
		else: _icon(k,Vector2(x+49,76))
		_text(data[0],x,119,14,INK,98)
	var tip := "Trái  Đặt      Phải  Tháo      %s  Xoay %d°      %s  Dời đồ      Lăn chuột  Chọn      Esc  Thoát" % [_key("rotate_piece"),build.turn*90,_key("move_piece")]
	_plate(Rect2(53,-37,746,32),Color("143733f2"))
	_text(tip,53,-15,15,WHITE,746)
	var homes := build.housing.houses
	# Khi có nhiều nhà, bảng trên cùng ưu tiên cửa gần người chơi nhất.
	var title := "Nhà ở   ·   "+build.housing.reason
	if not homes.is_empty():
		var best: Dictionary = homes.values()[0]
		for home in homes.values():
			if Vector3(home.door).distance_to(build.tool.player.position)<Vector3(best.door).distance_to(build.tool.player.position): best=home
		title = "%s   ·   %d ô sàn   ·   %s   ·   %d nội thất   ·   %d/3" % [best.id,best.area,"Có mái" if best.roof else "Thiếu mái",best.furniture,best.quality]
	_plate(Rect2(184,-534,484,39),INK,14)
	_text(title,184,-509,16,MINT if not homes.is_empty() else WHITE,484)
	if build.target_id and build.world.plot.objects.has(build.target_id):
		var target: String = catalog[build.world.plot.objects[build.target_id].kind][0]
		_plate(Rect2(307,-87,238,32),INK)
		_text("Đang trỏ  ·  "+target,307,-65,15,GOLD,238)

## Chiếu chính các mặt màu của mô hình lên thẻ chọn, không cần viewport phụ.
## Sắp tam giác từ xa tới gần rồi vẽ lên ô theo màu đỉnh gốc.
func _icon(kind: String, center: Vector2) -> void:
	var mesh := Builder.Models.get_mesh(kind,true)
	var arrays := mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var light := Vector3(0.55,0.55,1)
	var faces := []
	var bounds := mesh.get_aabb()
	var scale_factor := 40.0/maxf(bounds.size.y+0.42*bounds.size.z,bounds.size.x+0.55*bounds.size.z)
	for i in range(0,idx.size(),3):
		# Bỏ mặt khuất rồi chiếu các đỉnh 3D vào khung 40 px.
		var normal: Vector3 = arrays[Mesh.ARRAY_NORMAL][idx[i]]
		if normal.dot(light)<=0: continue
		var poly := PackedVector2Array()
		var depth := 0.0
		for j in 3:
			var v := verts[idx[i+j]]-bounds.get_center()
			poly.append(center+Vector2(v.x-0.55*v.z,0.24*v.x+0.42*v.z-v.y)*scale_factor)
			depth += v.dot(light)
		var c := colors[idx[i]].linear_to_srgb().darkened(0.22 if normal.x>0 else 0.0)
		faces.append([depth,poly,c])
	faces.sort_custom(func(a,b): return a[0]<b[0])
	for f in faces: draw_colored_polygon(f[1],f[2])
