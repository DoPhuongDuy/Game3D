extends TextureRect
## Bàn đục tạm dừng thế giới. Ghi vật phẩm vào kho khi nhấn Nhận đồ.
const Block = preload("res://scripts/building/carving.gd")
const Catalog = preload("res://scripts/building/catalog.gd")
var decorated := false
var block := Block.new()
var history := []
var model := "stairs"
var cam := Camera3D.new()
var piece := MeshInstance3D.new()
var cursor := MeshInstance3D.new()
var yaw := -0.65
var pitch := 0.47
var info: Label
var host
var drawing := false
var drag := preload("res://scenes/ui/carving_orbit.gd").new()

var name_field: LineEdit
var dialog: FileDialog
var counter: Label
var quantity := 1
var maximum := 1
const Files = preload("res://scripts/building/pattern_files.gd")

## Hiện số món trên số khối cầm tay. Workshop kiểm tra lại khi xác nhận.
func adjust(delta: int) -> void:
	quantity = clampi(quantity+delta,1,maximum)
	counter.text = "%d / %d" % [quantity,maximum]

## Tạo ảnh chụp dữ liệu hiện tại. Tên chỉ dùng để hiển thị, không dùng làm đường dẫn thư viện.
func snapshot() -> Dictionary:
	var title := name_field.text.strip_edges()
	if title=="": title = Catalog.LIST[model][0]+" "+Time.get_time_string_from_system().replace(":","-")
	return {"name":title,"kind":model,"bits":block.bits.duplicate(),"colored":decorated}

## Lưu hình mới trong nhóm hiện tại mà không trừ khối hoặc tạo vật phẩm.
func save_shape() -> void:
	var shape := snapshot()
	info.text = "Đã lưu trong nhóm "+Catalog.LIST[model][0] if Files.save(shape) else "Không lưu được hình"

## Xuất bản sao đến vị trí được chọn, giữ nguyên bản nháp đang chỉnh.
func export_shape() -> void:
	dialog.show_picker(snapshot())

## Dùng kiểu chữ và nút của Showcase. Vùng giữa nhận tọa độ chuột theo pixel của viewport.
func build(page, kind: String, shape: Dictionary) -> void:
	host = page
	model = kind
	# Tên và kiểu trang trí thuộc hình, còn va chạm luôn theo loại đang mở.
	if model in ["chair","shelf","door","table"]: yaw += PI
	decorated = shape.colored
	page._panel(Rect2(0,0,1280,720),Color("092729cc"),0)
	page._panel(Rect2(60,40,1160,640),page.PAPER)
	page._text("Xưởng đục gỗ",98,66,34)
	page._text("PHÔI ĐANG ĐỤC",98,160,16)
	page._text(Catalog.LIST[kind][0],96,194,25)
	name_field = LineEdit.new()
	name_field.position = Vector2(96,243)
	name_field.size = Vector2(198,46)
	name_field.max_length = 32
	name_field.placeholder_text = "Tên hình mới"
	name_field.text = shape.name if shape.has("bits") else ""
	# Giữ ô tên cùng bảng màu với các nút, viền vàng khi đang nhập.
	name_field.add_theme_font_size_override("font_size",17)
	var field: StyleBoxFlat = page._box(Color("e6efdf"),10)
	field.set_content_margin_all(10)
	name_field.add_theme_stylebox_override("normal",field)
	var focus: StyleBoxFlat = page._box(Color.TRANSPARENT,10)
	focus.set_border_width_all(2)
	focus.border_color = page.HONEY
	name_field.add_theme_stylebox_override("focus",focus)
	name_field.add_theme_color_override("font_color",page.INK)
	name_field.add_theme_color_override("caret_color",page.INK)
	name_field.add_theme_color_override("font_placeholder_color",Color("45625c"))
	name_field.text_submitted.connect(func(_value): name_field.release_focus())
	page.ui.add_child(name_field)
	page._button("SaveShape","Lưu hình",96,302,198,save_shape)
	page._button("Export","Xuất tệp",96,368,198,export_shape)
	page._button("Change","Đổi hình",96,434,198,page.pick_pattern.bind(model))
	page._text("1 khối / món" if page.Modes.current().uses_items() else "Sáng tạo · Miễn phí",96,521,17)
	dialog = preload("res://scenes/ui/pattern_dialog.gd").new()
	page.ui.add_child(dialog)
	page._text("Trái     Đục từng ô\nPhải    Bù một ô\nLăn      Thu phóng",948,135,18)
	page._text("XOAY GÓC NHÌN",948,235,15)
	page._text("Kéo chuột giữa\nhoặc Alt + kéo trái",948,263,18)
	page._button("Undo","Z    Hoàn tác",946,341,225,undo)
	var bag = page.valley.tool.bag
	maximum = bag.slots[bag.selected].y
	page._text("SỐ LƯỢNG",946,412,16)
	page._button("Minus","−",946,441,54,adjust.bind(-1))
	page._button("Plus","+",1117,441,54,adjust.bind(1))
	counter = page._text("",1000,454,20)
	counter.size.x = 117
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	adjust(0)
	page._button("Max","Tối đa",946,507,108,adjust.bind(maximum))
	page._button("Close","Hủy",1063,507,108,page.close_carving)
	page._button("Finish","Nhận đồ   →",946,573,225,confirm,true)
	info = page._text("",330,599,18)
	dialog.report.connect(info.set_text)
	page._panel(Rect2(320,132,590,444),Color("163b3b"),14)
	# Thế giới 3D riêng tránh đèn và tia chuột xuyên sang cảnh đang chơi.
	position = Vector2(320,132)
	size = Vector2(590,444)
	page.ui.add_child(self)
	var vp := SubViewport.new()
	vp.size = Vector2i(size)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	texture = vp.get_texture()
	vp.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.85
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.54
	cam.environment = env
	var light := DirectionalLight3D.new()
	vp.add_child(light)
	light.rotation = Vector3(-0.94,-0.65,0)
	# Rọi nhẹ từ dưới lên để phân biệt đáy và hai cạnh khuất khi xoay phôi.
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.58
	fill.rotation = Vector3(0.80,2.95,0)
	vp.add_child(fill)
	vp.add_child(piece)
	vp.add_child(cursor)
	var box := BoxMesh.new()
	box.size = Vector3.ONE*0.066
	cursor.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("fff369")
	cursor.material_override = mat
	mouse_exited.connect(cursor.hide)
	get_window().focus_exited.connect(_stop_drag)
	# Chỉ khởi tạo sau khi đã chọn mẫu trong thư viện.
	if shape.has("bits"): block.restore(shape.bits)
	elif decorated: block.from_model(model)
	else: block.preset(model)
	orbit()
	refresh()

## Từ góc nhìn hiện tại, đặt camera hướng về tâm khối. Cho phép nhìn cả mặt dưới.
func orbit() -> void:
	pitch = clampf(pitch,-1.53,1.53)
	var center := Block.pose(model,false).origin+Vector3.UP*Block.dimensions(model).y*0.5
	cam.look_at_from_position(center+Vector3(sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))*3,center)
	cursor.hide()

## Mỗi nét lưu một bản sao 512 byte. Kiểu va chạm giữ nguyên suốt phiên.
func remember() -> void:
	history.append(block.bits.duplicate())
	if history.size()>64: history.pop_front()

## Đưa các ô về trạng thái trước nét đục.
func undo() -> void:
	if history.is_empty(): return
	block.restore(history.pop_back())
	refresh()

## Ghép lại mặt ngoài khi thay đổi phôi và cập nhật số ô còn lại trên HUD.
func refresh() -> void:
	var dims := Block.dimensions(model)
	if cursor.scale!=dims:
		cursor.scale = dims
		cam.size = 1.85 + maxf(dims.y,dims.z) - 1
		orbit()
	piece.mesh = block.mesh_for(block.bits,model,model in ["lamp","forge"],decorated)
	var label: String = "Thang 2 bậc" if model=="stairs" else Catalog.LIST[model][0]
	info.text = "16 × 16 × 16    •    %d ô    •    Va chạm  %s" % [block.count,label]
	cursor.hide()

## Gửi thành phẩm đến kho, chỉ đóng xưởng sau khi ghi thành công.
func confirm() -> void:
	var store = host.valley.tool.storage
	var msg := preload("res://scripts/building/workshop.gd").finish(store,model,block.bits,decorated,quantity)
	if msg!="":
		info.text = msg
		return
	host.close_carving()
	host.hud.message("Đã nhận %d × " % quantity+Catalog.LIST[model][0]+"  ·  Chuột phải để đặt" if store.furniture.designs.has(store.bag.held()) else "Đã nhận %d món vào kho  ·  I để chuyển lên thanh nhanh" % quantity)

## Phím chuyển từ Main. Bàn đục giữ toàn bộ phím để tránh di chuyển nhân vật.
func key(code: Key) -> void:
	match code:
		KEY_ESCAPE: host.close_carving()
		KEY_Z: undo()
		KEY_Q: yaw -= PI/8
		KEY_E: yaw += PI/8
		KEY_W: pitch += PI/8
		KEY_S: pitch -= PI/8
		_: return
	if is_inside_tree(): orbit()

## Duyệt các ô theo tia trong lưới 16³. Trả ô đặc đầu tiên hoặc ô trống sát mặt để bù.
func pick(pixel: Vector2, add: bool) -> Vector3i:
	# Đưa tia về lưới chuẩn để đục đúng ô trên cửa và rào cao hơn một khối.
	var dims := Block.dimensions(model)
	var start := ((cam.project_ray_origin(pixel)-Block.pose(model,false).origin)/dims+Vector3(0.5,0,0.5))*16
	var ray := cam.project_ray_normal(pixel)/dims
	var cell := Vector3i(start.floor())
	var step := Vector3i(ray.sign())
	var dt := Vector3.ONE/ray.abs().max(Vector3.ONE*0.000001)
	var edge := (Vector3(cell)-start+Vector3(step).max(Vector3.ZERO))*Vector3(step)*dt
	for i in 3:
		if step[i]==0: edge[i]=INF
	var prev := cell
	for i in 128:
		if block.solid(cell): return prev if add else cell
		prev = cell
		var axis := edge.min_axis_index()
		edge[axis] += dt[axis]
		cell[axis] += step[axis]
	return Vector3i(-1,-1,-1)

## Trả lại con trỏ và kết thúc nét hiện tại khi đổi cửa sổ.
func _stop_drag() -> void:
	drag.stop()
	drawing = false
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	cursor.hide()

## Chỉ nhận chuột trong khung phôi. Kéo một nét đục dùng chung một mốc hoàn tác.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed: name_field.release_focus()
	# Xoay chỉ thay đổi camera, không ghi lịch sử hay sửa ô. Thả ra có thể đục ngay.
	if drag.consume(event,size):
		drawing = false
		mouse_default_cursor_shape = Control.CURSOR_DRAG if drag.button!=MOUSE_BUTTON_NONE else Control.CURSOR_ARROW
		yaw = wrapf(yaw+drag.delta.x,-PI,PI)
		pitch += drag.delta.y
		orbit()
		accept_event()
		return
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	var add := false
	var cut := false
	if event is InputEventMouseButton:
		drawing = false
		if not event.pressed: return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: cam.size = maxf(0.65,cam.size-0.15)
			MOUSE_BUTTON_WHEEL_DOWN: cam.size = minf(3,cam.size+0.15)
			MOUSE_BUTTON_LEFT: cut = true
			MOUSE_BUTTON_RIGHT: add = true
	elif event is InputEventMouseMotion:
		cut = drawing and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0
		if cut and event.position.distance_to(last)<7: return
	else: return
	var p := pick(event.position,add)
	cursor.visible = p[p.min_axis_index()]>=0 and p[p.max_axis_index()]<16
	if not cursor.visible: return
	cursor.position = Block.pose(model,false).origin+((Vector3(p)+Vector3.ONE*0.5)/16-Vector3(0.5,0,0.5))*Block.dimensions(model)
	if not cut and not add: return
	if not drawing: remember()
	drawing = cut
	last = event.position
	if (block.fill(p) if add else block.chip(p)): refresh()

var last := Vector2.ZERO
