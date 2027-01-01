extends Control
## Màn hình chọn ngoại hình. Mỗi lần đổi mục chỉ dựng lại phần điều khiển,
## góc xoay của bệ được giữ nguyên. Esc bỏ bản nháp, Lưu mới ghi xuống đĩa.
signal closed
const Look = preload("res://scripts/player/appearance.gd")
const Equipment = preload("res://scripts/player/equipment.gd")
const Stats = preload("res://scripts/player/character_stats.gd")
const Stage = preload("res://scenes/ui/portrait_stage.gd")
const INK := Color("163e40")
const IVORY := Color("fffaef")
const MINT := Color("e4ecdf")
const GOLD := Color("ffc35d")
const MUTED := Color("4b6b65")
var draft: Look
var stage := Stage.new()
var controls := Control.new()
var font := SystemFont.new()
var equipment_tab := false
var status: Label


func _ready() -> void:
	size = Vector2(1280,720)
	font.font_names = PackedStringArray(["Segoe UI","Arial"])
	font.font_weight = 700
	draft = Look.read_profile()
	stage.position = Vector2(18,41)
	add_child(stage)
	add_child(controls)
	controls.mouse_filter = MOUSE_FILTER_IGNORE
	_refresh()


## Nền sáng dần sau đầu nhân vật, điểm vàng lặp lại ở hai bên bệ.
func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),IVORY)
	draw_rect(Rect2(0,0,636,720),INK)
	for i in range(44,0,-1):
		draw_circle(Vector2(318,279),i*9.0,Color("205052").lerp(Color("68928a"),1.0-i/44.0))
	draw_rect(Rect2(636,0,644,720),IVORY)
	for r in [215,226]:
		draw_arc(Vector2(318,277),r,0,TAU,120,Color("f6d69347"),1.5,true)
	for x in [92,544]:
		var pt := Vector2(x,277)
		draw_colored_polygon(PackedVector2Array([pt+Vector2.UP*11,pt+Vector2.RIGHT*6,pt+Vector2.DOWN*11,pt+Vector2.LEFT*6]),GOLD)


func _label(value:String, x:int, y:int, px:int, col:=INK, width:=0) -> Label:
	var label := Label.new()
	label.position = Vector2(x,y)
	label.text = value
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",col)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	if width>0:
		label.size.x = width
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	controls.add_child(label)
	return label


func _box(fill:Color,r:int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=fill
	style.set_corner_radius_all(r)
	return style


func _button(id:String, title:String, rect:Rect2, action:Callable, fill:=MINT, px:=19) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.text = title
	btn.position = rect.position
	btn.size = rect.size
	btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	btn.add_theme_font_override("font",font)
	btn.add_theme_font_size_override("font_size",px)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		btn.add_theme_color_override(state,IVORY if fill==INK else INK)
	btn.add_theme_stylebox_override("normal",_box(fill,12))
	btn.add_theme_stylebox_override("hover",_box(fill.lightened(0.12),12))
	btn.add_theme_stylebox_override("pressed",_box(fill.darkened(0.1),12))
	btn.pressed.connect(action)
	controls.add_child(btn)
	return btn


func _refresh() -> void:
	for child in controls.get_children():
		controls.remove_child(child)
		child.queue_free()
	stage.show_profile(draft)
	_label("B Ế N   T H Ô N G      /      0%d   ·   03" % (draft.look.style+1),0,22,15,GOLD,636)
	_label(Look.STYLES[draft.look.style],150,565,34,IVORY,336)
	_button("Previous","‹",Rect2(109,564,52,52),_preset.bind(-1),GOLD,32)
	_button("Next","›",Rect2(475,564,52,52),_preset.bind(1),GOLD,32)
	_label("Kéo để xoay   ·   Lăn chuột để thu phóng",0,622,16,Color("cfede3"),636)
	_button("Try","Thử động tác",Rect2(228,658,180,42),_strike,MINT,17)
	_label("Nhân vật",683,30,39)
	_button("Looks","Ngoại hình",Rect2(684,101,265,52),_tab.bind(false),MINT if equipment_tab else INK)
	_button("Gear","Trang bị",Rect2(960,101,269,52),_tab.bind(true),INK if equipment_tab else MINT)
	if equipment_tab: _equipment()
	else: _appearance()
	var stats := Stats.new(draft.gear)
	status = _label("Máu  %d      Thể lực  %d      Công  %d      Giáp  %d" % [stats.max_hp,stats.max_stamina,stats.attack,stats.armor],684,563,18,INK,545)
	_button("Cancel","Quay lại",Rect2(684,620,194,60),closed.emit)
	_button("Save","Lưu nhân vật",Rect2(893,620,336,60),_save,GOLD,21)


## Từng màu dùng đúng mã màu của mô hình 3D. Viền đậm thể hiện lựa chọn.
func _palette(title:String, id:String, values:Array, y:int) -> void:
	_label(title,686,y+7,19)
	for i in values.size():
		var rect := Rect2(845+i*66,y,50,44)
		var fill := Color(values[i])
		var swatch := _button(id+str(i),"",rect,_choose.bind(id,i),fill)
		swatch.tooltip_text = title+"  "+str(i+1)
		if draft.look[id]==i:
			for state in ["normal","hover"]:
				var box := _box(fill,12)
				box.set_border_width_all(3)
				box.set_expand_margin_all(4)
				box.border_color = INK
				swatch.add_theme_stylebox_override(state,box)
			_label("✓",int(rect.position.x),y+6,21,IVORY if fill.get_luminance()<0.48 else INK,50)


func _appearance() -> void:
	_label("Kiểu tóc",686,196,19)
	for i in Look.CUTS.size():
		_button("cut"+str(i),Look.CUTS[i],Rect2(843+i*131,184,124,49),_choose.bind("cut",i),INK if draft.look.cut==i else MINT,17)
	_palette("Màu tóc","hair",Look.HAIR,262)
	_palette("Màu da","skin",Look.SKIN,338)
	_palette("Màu vải","cloth",Look.CLOTH,414)
	_label("Râu",686,500,19)
	for i in 2:
		_button("beard"+str(i),["Cạo gọn","Râu quai nón"][i],Rect2(843+i*197,489,188,49),_choose.bind("beard",i),INK if draft.look.beard==i else MINT,17)


func _equipment() -> void:
	_label("Bấm vào từng ô để đổi món hoặc tháo ra.",685,173,17,MUTED)
	var i := 0
	for slot in Equipment.SLOTS:
		var x := 684 + (i%2)*276
		var y := 217 + (i/2)*84
		var id: String = draft.gear.worn[slot]
		var b := _button(slot,"",Rect2(x,y,266,72),_cycle.bind(slot),MINT if id!="" else Color("f1eee5"))
		b.tooltip_text = Equipment.SLOTS[slot][0] + " · Bấm để đổi"
		_label(Equipment.SLOTS[slot][0],x+16,y+7,14,MUTED)
		_label(Equipment.ITEMS[id].title,x+16,y+29,19)
		_label("›",x+232,y+12,29,MUTED)
		i+=1


func _tab(value:bool) -> void:
	equipment_tab = value
	_refresh()


func _preset(delta:int) -> void:
	draft.preset(posmod(draft.look.style+delta,Look.STYLES.size()))
	_refresh()


func _choose(key:String, index:int) -> void:
	draft.look[key] = index
	_refresh()


func _cycle(slot:String) -> void:
	draft.gear.cycle(slot)
	_refresh()


func _strike() -> void:
	stage.model.strike()


func _save() -> void:
	if draft.save(): closed.emit()
	else: status.text = "Không thể lưu ngoại hình. Hãy thử lại."
