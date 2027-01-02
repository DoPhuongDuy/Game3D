extends Node3D

## Giữ menu và trạng thái của Game Core. Địa hình chỉ nối qua Valley.
const Valley = preload("res://scenes/world/valley.gd")
const HUD = preload("res://scenes/ui/world_hud.gd")
const Modes = preload("res://scripts/modes/modes.gd")
const INK := Color("143e40")
const PAPER := Color("fffae8")
const HONEY := Color("ffc259")
@export var is_menu := false
var valley := Valley.new()
var ui := CanvasLayer.new()
var hud: HUD
var options := false
var carving
var carving_open := false
var inventory_open := false
var wardrobe_open := false
var bold := SystemFont.new()
var first_button: Button
var settings_panel := preload("res://scenes/ui/settings_panel.gd").new()

## Kiểm tra hai tay trước khi tạm dừng. HUD nhận lý do nếu không mở được.
func open_carving() -> void:
	if GameManager.state!=GameManager.State.PLAYING: return
	var msg: String = valley.builder.equip_chisel()
	if msg!="":
		hud.message(msg)
		return
	carving_open = true
	if not GameManager.toggle_pause(): carving_open = false

## Trả điều khiển cho thế giới. Phôi chưa đặt không làm thay đổi số gỗ.
func close_carving() -> void:
	carving_open = false
	carving = null
	GameManager.toggle_pause()

func _ready() -> void:
	bold.font_names = PackedStringArray(["Segoe UI","Arial"])
	bold.font_weight = 800
	# Khởi tạo thế giới qua cùng một lớp ở cả menu và cảnh chơi.
	valley.is_menu = is_menu
	add_child(valley)
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	EventBus.state_changed.connect(_on_state)
	_build()

## Mỗi trang có bộ nút riêng. Dùng GameManager làm nguồn trạng thái duy nhất.
func _on_state(_old: int, _new: int) -> void:
	if not is_inside_tree():
		return
	options = false
	_build()

func _box(color: Color, radius: int, depth := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.border_width_bottom = depth
	style.border_color = color.darkened(0.23)
	return style

func _panel(rect: Rect2, color: Color, radius := 18) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", _box(color,radius))
	ui.add_child(panel)

func _text(value: String, x: int, y: int, px: int, color := INK) -> Label:
	var label := Label.new()
	label.text = value
	label.position = Vector2(x,y)
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_font_override("font",bold)
	ui.add_child(label)
	return label

func _button(id: String, title: String, x: int, y: int, w: int, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.name = id
	b.text = title
	b.position = Vector2(x,y)
	b.size = Vector2(w,56)
	b.focus_mode = Control.FOCUS_ALL
	var fill := HONEY if primary else Color("e6efdf")
	b.add_theme_stylebox_override("normal",_box(fill,13,4))
	b.add_theme_stylebox_override("hover",_box(fill.lightened(0.33),13,3))
	b.add_theme_stylebox_override("pressed",_box(fill.darkened(0.12),13))
	var focus := _box(Color.TRANSPARENT,15)
	focus.set_border_width_all(2)
	focus.border_color = INK
	focus.set_expand_margin_all(3)
	b.add_theme_stylebox_override("focus",focus)
	b.add_theme_font_override("font",bold)
	b.add_theme_font_size_override("font_size",21)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,INK)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(action)
	ui.add_child(b)
	if first_button == null:
		first_button = b
	return b

func _build() -> void:
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	hud = null
	first_button = null
	if carving_open:
		carving = preload("res://scenes/ui/carving_panel.gd").new()
		carving.build(self)
		return
	if inventory_open:
		var bag_ui := preload("res://scenes/ui/inventory_panel.gd").new()
		bag_ui.name = "Inventory"
		bag_ui.tool = valley.tool
		bag_ui.closed.connect(toggle_inventory)
		ui.add_child(bag_ui)
		return
	if wardrobe_open:
		var room := preload("res://scenes/ui/wardrobe.gd").new()
		room.name = "Wardrobe"
		room.closed.connect(close_wardrobe)
		ui.add_child(room)
		return
	# Làm dịu nền trong trang thiết lập để phân biệt với màn hình chính.
	if options:
		settings_panel.build(self)
		return
	elif is_menu:
		_panel(Rect2(112,148,197,34),INK,17)
		_text("G A M E 3 D     /    04",131,153,16,PAPER)
		_text("Bến Thông",105,183,81)
		_text("Thế giới voxel    ·    1.024 × 1.024",114,292,23)
		_button("Start","Vào thế giới     →",113,361,302,_go_preview,true)
		_button("Appearance","Ngoại hình",113,432,302,_open_wardrobe)
		_button("Options","Cài đặt",113,503,302,_open_settings)
		_button("Exit","Thoát",113,574,302,get_tree().quit)
	elif GameManager.state == GameManager.State.PAUSED:
		_game_menu()
	else:
		hud = HUD.new()
		hud.valley = valley
		ui.add_child(hud)
		valley.notice.connect(hud.message)
		# Bảng chỉ đọc Builder của Valley hiện tại. Tạm dừng có thể dựng lại UI mà không mất đồ.
		var palette := preload("res://scenes/ui/build_palette.gd").new()
		palette.build = valley.builder
		ui.add_child(palette)
		_button("Build",Settings.key_name(Settings.key("build"))+"    Xây dựng",1040,230,202,valley.builder.toggle_build,true).focus_mode = Control.FOCUS_NONE
		_button("Chisel","K    Đục gỗ",1040,296,202,open_carving).focus_mode = Control.FOCUS_NONE
		_button("Pause","Esc    Tạm dừng",1040,32,202,GameManager.toggle_pause)
		# Trả phím Space cho nhân vật ngay sau khi người chơi nhấn nút.
		var reset := _button("ResetView","R    Góc chéo",1040,98,202,valley.camera.reset_pitch)
		reset.focus_mode = Control.FOCUS_NONE
		reset.tooltip_text = "Khôi phục độ nghiêng, giữ hướng xoay và mức zoom"
		_button("Bag","I    Kho đồ",1040,164,202,toggle_inventory).focus_mode = Control.FOCUS_NONE
	if is_menu and not options:
		_text("v0.4.1     •     XÂY DỰNG VÀ NHÀ Ở",40,662,16,INK)
		_text("F3    Chẩn đoán",1107,660,18,INK)
	if is_menu or options or GameManager.state == GameManager.State.PAUSED:
		first_button.grab_focus()

## Cùng cơ chế dừng đồng hồ với Esc, nhưng mở đúng giao diện kho.
func toggle_inventory() -> void:
	if is_menu or options: return
	if not inventory_open and GameManager.state!=GameManager.State.PLAYING: return
	inventory_open = not inventory_open
	if not GameManager.toggle_pause(): inventory_open = not inventory_open


func _modal(title: String) -> void:
	_panel(Rect2(0,0,1280,720),Color(0.03,0.13,0.17,0.50),0)
	_panel(Rect2(445,184,390,362),INK,24)
	var heading := _text(title,445,209,34,PAPER)
	heading.size.x = 390
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

## Menu tạm dừng: một cột nút 44 px thẳng hàng ở giữa màn hình.
func _game_menu() -> void:
	_panel(Rect2(0,0,1280,720),Color(0.03,0.13,0.17,0.55),0)
	var heading := _text("Tạm dừng",0,150,28,PAPER)
	heading.size.x = 1280
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_small("Resume","Tiếp tục chơi",440,210,400,GameManager.toggle_pause,true)
	_small("OpenBag","Kho đồ",440,262,400,_resume_to_bag)
	_small("GameMode","Chế độ: "+Modes.current().title(),440,314,400,_cycle_mode)
	_small("Perspective","Góc nhìn: "+Settings.VIEW_NAMES[Settings.read("perspective")],440,366,400,_cycle_view)
	_small("Options","Cài đặt...",440,418,400,_open_settings)
	_small("OpenKeys","Phím tắt...",440,470,400,_open_settings.bind("keys"))
	_small("Menu","Lưu và về màn hình chính",440,538,400,_go_menu)


func _small(id: String, title: String, x: int, y: int, w: int, action: Callable, primary := false) -> Button:
	var b := _button(id,title,x,y,w,action,primary)
	b.size.y = 44
	b.add_theme_font_size_override("font_size",18)
	return b


## Đổi chế độ chơi ngay trong game như lệnh /gamemode.
func _cycle_mode() -> void:
	Settings.change("game_mode",(int(Settings.read("game_mode"))+1) % Modes.count())
	ui.get_node("GameMode").text = "Chế độ: "+Modes.current().title()


func _cycle_view() -> void:
	Settings.change("perspective",(int(Settings.read("perspective"))+1) % Settings.VIEW_NAMES.size())
	ui.get_node("Perspective").text = "Góc nhìn: "+Settings.VIEW_NAMES[Settings.read("perspective")]


func _resume_to_bag() -> void:
	if GameManager.toggle_pause(): toggle_inventory()

func _go_menu() -> void:
	GameManager.switch_scene("scene.menu")

func _go_preview() -> void:
	GameManager.switch_scene("scene.preview")

func _open_settings(view := "root") -> void:
	settings_panel.view = view
	options = true
	_build()


func _open_wardrobe() -> void:
	wardrobe_open = true
	valley.hide()
	_build()


func close_wardrobe() -> void:
	wardrobe_open = false
	valley.show()
	_build()

func close_settings() -> void:
	if settings_panel.back(): return
	options = false
	_build()
