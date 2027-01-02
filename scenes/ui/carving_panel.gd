extends TextureRect
## Bàn đục tạm dừng thế giới. Chỉ gửi bản sao sang Builder khi nhấn Xem trước.
const Block = preload("res://scripts/building/carving.gd")
var block := Block.new()
var history := []
var model := "stairs"
var cam := Camera3D.new()
var piece := MeshInstance3D.new()
var cursor := MeshInstance3D.new()
var yaw := -0.65
var pitch := 0.47
var info: Label
var angle := Vector3.ZERO
var host
var drawing := false

## Dùng kiểu chữ và nút của Showcase. Vùng giữa nhận tọa độ chuột theo pixel của viewport.
func build(page) -> void:
	host = page
	page._panel(Rect2(0,0,1280,720),Color("092729cc"),0)
	page._panel(Rect2(60,40,1160,640),page.PAPER)
	page._text("Xưởng đục gỗ",98,66,34)
	page._text("MẪU PHÔI",98,151,16)
	for opt in [["Hai bậc",2],["Năm bậc",5],["Ghế",-1],["Khối đặc",0]]:
		var y := 184 + [2,5,-1,0].find(opt[1])*68
		page._button("Preset"+str(y),opt[0],96,y,195,preset.bind(opt[1]))
	page._text("KIỂU VA CHẠM",98,472,16)
	page._button("AsStairs","Thang  ·  2 bậc",96,505,195,choose.bind("stairs"))
	page._button("AsSeat","Ghế",96,573,195,choose.bind("chair"))
	page._text("Trái     Đục từng ô\nPhải    Bù một ô\n\nQ / E   Xoay ngang\nW / S   Nghiêng\nLăn      Thu phóng",948,160,20)
	page._button("Undo","Z    Hoàn tác",946,379,225,undo)
	page._button("Close","Esc    Hủy",946,505,225,page.close_carving)
	page._button("Preview","Xem trước   →",946,573,225,confirm,true)
	info = page._text("",330,599,20)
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
	orbit()
	preset(2)
	history.clear()

## Từ góc nhìn hiện tại, đặt camera hướng về tâm khối. Cho phép nhìn cả mặt dưới.
func orbit() -> void:
	pitch = clampf(pitch,-1.53,1.53)
	var center := Vector3.UP*0.5
	cam.look_at_from_position(center+Vector3(sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))*3,center)
	cursor.hide()

## Lưu cả kiểu va chạm cùng hình để hoàn tác đổi mẫu. Chỉ giữ 64 mốc gần nhất.
func remember() -> void:
	history.append([block.bits.duplicate(),model])
	if history.size()>64: history.pop_front()

## Đưa hình và loại vật thể cũ trở lại khung xem.
func undo() -> void:
	if history.is_empty(): return
	var old: Array = history.pop_back()
	block.restore(old[0])
	model = old[1]
	refresh()

## Đổi hộp va chạm mà không sửa một ô nào trên hình.
func choose(kind: String) -> void:
	remember()
	model = kind
	refresh()

## Mẫu đặc giữ loại đã chọn để người chơi tự đục từ đầu.
func preset(n: int) -> void:
	remember()
	if n!=0: model = "chair" if n<0 else "stairs"
	block.preset(n)
	refresh()

## Ghép lại mặt ngoài khi thay đổi phôi và cập nhật số ô còn lại trên HUD.
func refresh() -> void:
	piece.mesh = block.mesh_for(block.bits)
	info.text = "16 × 16 × 16    •    %d ô    •    %s" % [block.count,"Thang 2 bậc" if model=="stairs" else "Ghế"]
	cursor.hide()

## Trả bản đục cho Builder sau khi đóng màn hình để không bị lệnh tạm dừng hủy.
func confirm() -> void:
	host.close_carving()
	host.valley.builder.preview_carving(model,block.bits)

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
	var start := (cam.project_ray_origin(pixel)+Vector3(0.5,0,0.5))*16
	var ray := cam.project_ray_normal(pixel)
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

## Chỉ nhận chuột trong khung phôi. Kéo một nét đục dùng chung một mốc hoàn tác.
func _gui_input(event: InputEvent) -> void:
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
	cursor.position = (Vector3(p)+Vector3.ONE*0.5)/16-Vector3(0.5,0,0.5)
	if not cut and not add: return
	if not drawing: remember()
	drawing = cut
	last = event.position
	if (block.fill(p) if add else block.chip(p)): refresh()

var last := Vector2.ZERO
