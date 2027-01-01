extends RefCounted
## Hai trang dùng chung hàm vẽ của Showcase. Lớp này chỉ đổi cài đặt,
## Settings chịu trách nhiệm kiểm tra giá trị và lưu cấu hình xuống đĩa.
const INK := Color("153e3e")
const MUTED := Color("4a6962")
var page: Node
var graphics := true
var status: Label


## Dùng chung bảng ở menu chính và khi tạm dừng. Mỗi lần đổi trang chỉ dựng
## nút của trang được chọn để phím Tab không di chuyển tới nút bị che.
func build(host: Node) -> void:
	page = host
	page._panel(Rect2(0,0,1280,720),Color("092f39a0"),0)
	page._panel(Rect2(310,82,660,556),Color("fffbef"),24)
	page._text("Cài đặt",342,105,34)
	var controls := _tab("Controls","Điều khiển",342,false)
	var video := _tab("Graphics","Đồ họa",646,true)
	if graphics:
		_build_video()
		video.grab_focus()
	else:
		_build_controls()
		controls.grab_focus()
	status = page._text("Tự động lưu thay đổi",342,575,16,MUTED)
	page._button("Back","Quay lại    Esc",748,551,190,page.close_settings,true)
	_refresh()


func _tab(id: String, title: String, x: int, video: bool) -> Button:
	var b: Button = page._button(id,title,x,167,292,_select.bind(video))
	if graphics == video:
		b.add_theme_stylebox_override("normal",page._box(INK,13,3))
		b.add_theme_stylebox_override("hover",page._box(INK.lightened(0.1),13,3))
		b.add_theme_stylebox_override("pressed",page._box(INK,13))
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			b.add_theme_color_override(state,Color("fffaf0"))
	return b


func _select(video: bool) -> void:
	if graphics != video:
		graphics = video
		page._build()


## Mỗi hàng có cùng chiều rộng để các nút tăng, giảm nằm thẳng cột.
func _row(y: int, title: String, hint: String) -> Label:
	page._panel(Rect2(342,y,596,82),Color("eff3e7"),14)
	page._text(title,360,y+11,20)
	return page._text(hint,360,y+44,15,MUTED)


func _build_video() -> void:
	_row(242,"Tầm render","").name = "Coverage"
	_stepper("Radius","radius",242,1)
	_row(335,"Giới hạn FPS","Số khung hình tối đa mỗi giây")
	page._button("FPS","",698,348,222,_cycle_fps)
	_row(428,"Bóng đổ","Tắt để giảm tải cho GPU")
	page._button("Shadow","",698,441,222,_toggle.bind("shadows"))
	page._text("Tầm xa hơn cần thêm bộ nhớ và thời gian nạp.",345,519,16,MUTED)


func _build_controls() -> void:
	_row(242,"Độ nhạy xoay","Giữ Ctrl và kéo chuột trái để xoay")
	_stepper("Speed","sensitivity",242,25)
	_row(335,"Đảo chiều dọc","Đổi hướng nghiêng khi kéo lên hoặc xuống")
	page._button("Invert","",698,348,222,_toggle.bind("invert_y"))
	_row(428,"Độ nghiêng ban đầu","Phím R giữ nguyên hướng xoay và zoom")
	if not page.is_menu:
		page._button("Restore","Về góc chéo",698,441,222,_restore)
	else:
		page._text("R",802,453,21)
	page._text("WASD chạy   •   Shift đi bộ   •   Space nhảy   •   F tương tác   •   G đổi góc",345,519,15,MUTED)


func _stepper(id: String, key: String, y: int, amount: int) -> void:
	for sign_value in [-1,1]:
		var down: bool = sign_value < 0
		var name := id + ("Down" if down else "Up")
		var action := _change.bind(key,amount*sign_value)
		var b: Button = page._button(name,"−" if down else "+",698 if down else 864,y+13,56,action)
		b.add_theme_stylebox_override("disabled",page._box(Color("e7ebdf"),13))
		b.add_theme_color_override("font_disabled_color",Color("9ba99f"))
	var value: Label = page._text("",754,y+25,21)
	value.name = id
	value.size.x = 110
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Bán kính r bao quanh một cột giữa nên mỗi cạnh có 2r + 1 cột.
## Sát rìa thế giới thì số vùng thực tế có thể thấp hơn con số tối đa.
func _refresh() -> void:
	var ui: CanvasLayer = page.ui
	if graphics:
		var radius: int = Settings.read("radius")
		var side := 2 * radius + 1
		ui.get_node("Coverage").text = "Tối đa %d vùng   ·   %d block mỗi cạnh" % [side*side,side*16]
		ui.get_node("Radius").text = "%d × %d" % [side,side]
		ui.get_node("RadiusDown").disabled = radius <= Settings.MIN_RADIUS
		ui.get_node("RadiusUp").disabled = radius >= Settings.MAX_RADIUS
		ui.get_node("FPS").text = "%d FPS" % Settings.read("fps")
		ui.get_node("Shadow").text = "Bật" if Settings.read("shadows") else "Tắt"
	else:
		var speed: int = Settings.read("sensitivity")
		ui.get_node("Speed").text = "%d%%" % speed
		ui.get_node("SpeedDown").disabled = speed <= Settings.MIN_SPEED
		ui.get_node("SpeedUp").disabled = speed >= Settings.MAX_SPEED
		ui.get_node("Invert").text = "Bật" if Settings.read("invert_y") else "Tắt"


func _change(key: String, delta: int) -> void:
	_save(key,int(Settings.read(key)) + delta)


func _toggle(key: String) -> void:
	_save(key,not Settings.read(key))


func _cycle_fps() -> void:
	var i := Settings.LIMITS.find(Settings.read("fps"))
	_save("fps",Settings.LIMITS[(i+1) % Settings.LIMITS.size()])


## Đọc lại giá trị thật nếu ghi đĩa không thành công.
func _save(key: String, value: Variant) -> void:
	if Settings.change(key,value):
		status.text = "Đã lưu cài đặt" if page.is_menu else "Đã lưu. Áp dụng khi tiếp tục chơi."
	else:
		status.text = "Không lưu được. Xem nhật ký F3."
	_refresh()


func _restore() -> void:
	page.valley.camera.reset_pitch()
	status.text = "Sẽ về góc chéo khi tiếp tục chơi"
