extends Control
## Hải đồ nền. Một điểm trên ảnh ứng với 20 × 20 ô, tra tọa độ dùng đủ 10.240 ô.
const Atlas = preload("res://scripts/world/continents.gd")
const SEA := Color("123f4e")
const WHITE := Color("fff8de")
const GOLD := Color("ffca61")
const Chart = preload("res://scenes/ui/biome_chart.gd")
const Bio = Atlas.Biomes
const MINT := Color("8ed7c3")
const BOX := Rect2(41,40,640,640)
const MARKS := [Vector2.ZERO,Vector2(47,31),Vector2(5,2),Vector2(-49,-24),Vector2(91,17),Vector2(-6,-4)]
static var chart: Chart
static var source: WeakRef
var buttons: Array[Button] = []
var regions: Array[Button] = []
var showing_regions := false
var mask: ImageTexture
var target: Vector2i
var hint: Label
var atlas: Atlas
var player: Vector2i
var cursor := Vector2i(-1,-1)
var selected := 0
var host

## Đặt hải đồ lên lớp tạm dừng. Không nạp thêm chunk hay thay vị trí người chơi.
func build(page) -> void:
	host = page
	atlas = page.valley.map.terrain.atlas
	var feet: Vector3 = page.valley.player.position
	player = Vector2i(floori(feet.x),floori(feet.z))
	if not source or source.get_ref()!=atlas:
		chart = Chart.new(atlas)
		source = weakref(atlas)
	page._panel(Rect2(0,0,1280,720),Color("081e28e8"),0)
	page._panel(Rect2(24,23,674,674),Color("275864"),19)
	page._panel(Rect2(715,23,541,674),WHITE,19)
	size = Vector2(1280,720)
	name = "WorldMap"
	page.ui.add_child(self)
	page._text("Năm lục địa",744,38,34)
	page._button("CloseMap","Esc   Đóng",1080,35,145,page.close_items)
	page._panel(Rect2(742,102,484,54),page.INK,12)
	var biome := atlas.sample(player.x,player.y).x
	page._text(Atlas.NAMES[atlas.region(player.x,player.y)]+" · "+Bio.NAMES[biome],755,117,17,GOLD)
	page._text("X %d   Z %d" % [player.x,player.y],1050,118,16,WHITE)
	page._button("BioTab","20 biome",742,166,236,_tab.bind(false)).size.y = 40
	page._button("RegionTab","5 lục địa",986,166,240,_tab.bind(true)).size.y = 40
	# Các nút giữ mã số cố định, tên tiếng Việt chỉ dùng để hiển thị.
	for id in range(1,Bio.NAMES.size()):
		var b: Button = page._button("Biome"+str(id),"          "+Bio.NAMES[id],742+244*((id-1)/10),218+39*((id-1)%10),236,_select.bind(id))
		b.add_theme_font_size_override("font_size",16)
		b.size.y = 34
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = chart.sites[id].is_empty()
		var swatch := ColorRect.new()
		swatch.color = Bio.color(id)
		swatch.position = Vector2(12,8)
		swatch.size = Vector2(18,18)
		swatch.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(swatch)
		buttons.append(b)
	for id in range(1,6):
		var b: Button = page._button("Region"+str(id),"%02d    %s" % [id,Atlas.NAMES[id]],742,232+72*(id-1),484,_select.bind(id))
		b.tooltip_text = "Diện tích  %d ô" % atlas.area[id]
		regions.append(b)
	hint = page._text("",748,618,18)
	page._text("Rê chuột để tra tọa độ   ·   1 ô lưới = 1.280 khối",748,656,16)
	_tab(false)

## Chuyển nhóm nút tại chỗ và bỏ lựa chọn của trang trước.
func _tab(regional: bool) -> void:
	showing_regions = regional
	for b in buttons: b.visible = not regional
	for b in regions: b.visible = regional
	_select(0)

## Tô vùng và trả mốc X/Z về nhãn dưới bảng. Chọn lại để bỏ lọc.
func _select(id: int) -> void:
	selected = 0 if selected==id else id
	mask = null
	hint.text = "Chọn một vùng để xem vị trí trên bản đồ."
	if selected:
		target = Atlas.project(Atlas.ANCHORS[id]) if showing_regions else chart.marker(id,player)
		if not showing_regions: mask = chart.mask(id)
		var title: String = Atlas.NAMES[id] if showing_regions else Bio.NAMES[id]
		hint.text = "%s    ·    X %d    Z %d" % [title,target.x,target.y]
	queue_redraw()

## Đổi vị trí chuột thành tọa độ thế giới. Ngoài khung thì bỏ chỉ báo.
func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseMotion: return
	cursor = Vector2i((event.position-BOX.position)*Atlas.SIZE/BOX.size.x) if BOX.has_point(event.position) else Vector2i(-1,-1)
	queue_redraw()

## Đưa tâm ô thế giới lên bản đồ theo trục X và Z.
func _point(cell: Vector2i) -> Vector2:
	return BOX.position+(Vector2(cell)+Vector2.ONE*0.5)*BOX.size.x/Atlas.SIZE

## Vẽ lưới, hướng bắc, số lục địa và vị trí người chơi lên ảnh đường bờ.
func _draw() -> void:
	draw_texture_rect(chart.texture,BOX,false)
	if mask: draw_texture_rect(mask,BOX,false)
	for i in range(1,8):
		var d := 80.0*i
		draw_line(BOX.position+Vector2(d,0),BOX.end-Vector2(640-d,0),Color("bbf1ec24"))
		draw_line(BOX.position+Vector2(0,d),BOX.end-Vector2(0,640-d),Color("bbf1ec24"))
	draw_rect(BOX,Color("80beb7"),false,1)
	var north := Vector2(627,607)
	draw_circle(north,26,Color("7cb6af"),false,1.5,true)
	draw_colored_polygon(PackedVector2Array([north+Vector2(0,-24),north+Vector2(-9,12),north,north+Vector2(9,12)]),GOLD)
	draw_string(host.bold,north-Vector2(16,34),"B",HORIZONTAL_ALIGNMENT_CENTER,32,17,WHITE)
	draw_string(host.bold,Vector2(62,76),"BẮC  ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,15,MINT)
	if mask:
		draw_circle(_point(target),17,GOLD,false,3.0,true)
	if showing_regions:
		for id in range(1,6):
			var anchor := _point(Atlas.project(Atlas.ANCHORS[id]))
			var pos: Vector2 = anchor+MARKS[id]
			if pos.distance_to(anchor)>20: draw_line(anchor,pos,WHITE,1.5,true)
			if selected==id: draw_circle(anchor,23,GOLD,false,2.0,true)
			draw_circle(pos,18,GOLD if selected==id else WHITE,true,-1,true)
			draw_string(host.bold,pos+Vector2(-17,7),str(id),HORIZONTAL_ALIGNMENT_CENTER,34,19,SEA)
	var here := _point(player)
	draw_circle(here,12,SEA,true,-1,true)
	draw_circle(here,9,WHITE,true,-1,true)
	draw_circle(here,6,Color("f05235"),true,-1,true)
	var label := "●   Vị trí của bạn"
	if cursor.x>=0:
		var data := atlas.sample(cursor.x,cursor.y)
		label = "%s     X %d    Y %d    Z %d" % [Bio.NAMES[data.x],cursor.x,data.y,cursor.y]
	draw_string(host.bold,Vector2(64,654),label,HORIZONTAL_ALIGNMENT_LEFT,-1,17,GOLD)
