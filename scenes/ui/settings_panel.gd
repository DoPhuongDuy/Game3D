extends RefCounted
## Khung màn cài đặt. Các trang (chính, Đồ họa, Điều khiển, Phím tắt, Âm
## thanh) là thành phần ghép vào PAGES; khung này cho chúng dùng chung cách
## dựng nút, thanh trượt, nút Mặc định/Xong, bắt phím và lưu. Settings kiểm
## tra, lưu xuống đĩa và áp dụng ngay.
const INK := Color("153e3e")
const PAPER := Color("fffaf0")
const MUTED := Color("cfe3da")
const LEFT_X := 330
const RIGHT_X := 650
const WIDE := 620
const HALF := 300
const ROW := 52
const TOP := 150
var page: Node
## root, video, controls, keys, audio
var view := "root"
var status: Label
var waiting := ""
var catcher: Catcher
## Các trang ghép vào khung cài đặt, theo tên trang.
var PAGES := {
	"root": preload("res://scenes/ui/settings_pages/root_page.gd").new(),
	"video": preload("res://scenes/ui/settings_pages/video_page.gd").new(),
	"controls": preload("res://scenes/ui/settings_pages/controls_page.gd").new(),
	"keys": preload("res://scenes/ui/settings_pages/keys_page.gd").new(),
	"audio": preload("res://scenes/ui/settings_pages/audio_page.gd").new(),
}


## Bắt đúng một phím tiếp theo để gán cho thao tác đang chọn. Esc để trống
## phím của thao tác đó (0), bấm chuột bất kỳ để hủy, giữ nguyên phím cũ (-1).
class Catcher extends Control:
	signal caught(code: int)

	func _input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			caught.emit(0 if event.keycode == KEY_ESCAPE else int(event.keycode))
		elif event is InputEventMouseButton and event.pressed:
			get_viewport().set_input_as_handled()
			caught.emit(-1)


func build(host: Node) -> void:
	page = host
	page._panel(Rect2(0,0,1280,720),Color(0.03,0.13,0.17,0.72),0)
	var current = _page()
	current.build(self)
	if view != "root": _footer(current.section())
	status = page._text("",0,668,15,MUTED)
	status.size.x = 1280
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_refresh()


## Esc hoặc Xong: trang con về trang chính, trang chính thì đóng hẳn.
func back() -> bool:
	if waiting != "":
		_stop_waiting()
		page._build()
		return true
	if view != "root":
		view = "root"
		page._build()
		return true
	return false


func _title(text: String) -> void:
	var label: Label = page._text(text,0,70,30,PAPER)
	label.size.x = 1280
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _pos(i: int) -> Vector2:
	return Vector2(LEFT_X if i%2==0 else RIGHT_X,TOP+(i/2)*ROW)


## Nút gọn cao 44 px như Minecraft.
func _button(id: String, x: int, y: int, w: int, action: Callable, primary := false) -> Button:
	var b: Button = page._button(id,"",x,y,w,action,primary)
	b.size.y = 44
	b.add_theme_font_size_override("font_size",18)
	return b


func _cell(i: int, id: String, action: Callable) -> Button:
	var p := _pos(i)
	return _button(id,int(p.x),int(p.y),HALF,action)


## Thanh trượt: nền giống nút, chữ "Tên: giá trị" nằm giữa, kéo để đổi.
func _slider(i: int, id: String, key: String, low: int, high: int, step: int) -> void:
	var p := _pos(i)
	page._panel(Rect2(p,Vector2(HALF,44)),Color("e6efdf"),13)
	var s := HSlider.new()
	s.name = id
	s.position = p + Vector2(16,27)
	s.size = Vector2(HALF-32,14)
	s.min_value = low
	s.max_value = high
	s.step = step
	s.value = int(Settings.read(key))
	s.focus_mode = Control.FOCUS_ALL
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var groove: StyleBoxFlat = page._box(Color("c9d6c4"),3)
	groove.content_margin_top = 2
	groove.content_margin_bottom = 2
	s.add_theme_stylebox_override("slider",groove)
	s.add_theme_stylebox_override("grabber_area",page._box(Color("9cb8a9"),3))
	s.add_theme_stylebox_override("grabber_area_highlight",page._box(Color("7fa593"),3))
	s.value_changed.connect(func(v: float): _save(key,int(v)))
	page.ui.add_child(s)
	var label: Label = page._text("",int(p.x),int(p.y)+1,16)
	label.name = id+"Label"
	label.size.x = HALF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _footer(reset_section: String) -> void:
	var y := 590
	if reset_section != "":
		_button("Reset",LEFT_X,y,HALF,_reset.bind(reset_section))
		_button("Back",RIGHT_X,y,HALF,back,true).grab_focus()
	else:
		_button("Back",LEFT_X,y,WIDE,back,true).grab_focus()


func _open(next: String) -> void:
	view = next
	page._build()


func _on_off(key: String) -> String:
	return "Bật" if Settings.read(key) else "Tắt"


func _show(id: String, text: String) -> void:
	var node: Control = page.ui.get_node_or_null(id)
	if node is Button: node.text = text
	elif node: page.ui.get_node(id+"Label").text = text


## Viết lại chữ trên mọi nút của trang đang mở từ giá trị thật trong Settings.
func _refresh() -> void:
	_page().refresh(self)
	if view != "root":
		_show("Reset","Mặc định")
		_show("Back","Xong")


## Trang đang mở. Mỗi trang là một thành phần riêng trong settings_pages/.
func _page():
	return PAGES.get(view,PAGES.root)


func _toggle(key: String) -> void:
	_save(key,not Settings.read(key))


func _cycle(key: String, options: Array) -> void:
	var i := options.find(Settings.read(key))
	_save(key,options[(i+1) % options.size()])


func _reset(section: String) -> void:
	Settings.reset(section)
	page._build()


## Đọc lại giá trị thật nếu ghi đĩa không thành công.
func _save(key: String, value: Variant) -> void:
	if Settings.read(key) == value: return
	if not Settings.change(key,value):
		status.text = "Không lưu được. Xem nhật ký F3."
	elif key == "radius" and not page.is_menu:
		status.text = "Vùng mới được nạp khi tiếp tục chơi."
	_refresh()


func _listen(action: String) -> void:
	_stop_waiting()
	waiting = action
	catcher = Catcher.new()
	catcher.caught.connect(_caught)
	page.ui.add_child(catcher)
	status.text = "Nhấn phím mới. Esc để trống, bấm chuột để hủy."
	_refresh()


func _caught(code: int) -> void:
	var action := waiting
	_stop_waiting()
	status.text = ""
	if code >= 0 and not Settings.bind(action,code):
		status.text = "Phím này dành cho hệ thống, hãy chọn phím khác."
	_refresh()


func _stop_waiting() -> void:
	waiting = ""
	if is_instance_valid(catcher): catcher.queue_free()
	catcher = null


func _restore() -> void:
	page.valley.camera.reset_pitch()
	status.text = "Sẽ về góc chéo khi tiếp tục chơi"
