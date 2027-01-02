extends RefCounted
## Thư viện chỉ chọn mẫu. Chưa nhận đồ thì không tiêu hao nguyên liệu.
const Block = preload("res://scripts/building/carving.gd")
const Catalog = preload("res://scripts/building/catalog.gd")
const Icon = preload("res://scenes/ui/build_palette.gd")
var host

const Files = preload("res://scripts/building/pattern_files.gd")
var model := ""
var notice: Label

## Trang đầu chọn va chạm. Trang kế tiếp chỉ liệt kê hình thuộc đúng loại đã chọn.
func build(page) -> void:
	host = page
	model = page.pattern.get("kind","")
	page._panel(Rect2(0,0,1280,720),Color("092729cc"),0)
	page._panel(Rect2(60,30,1160,660),page.PAPER)
	page._text("Chọn mẫu đục" if model=="" else "Chọn hình dạng",98,54,34)
	page._button("Import","Nhập tệp",780,51,180,open_file)
	page._button("Close","Esc    Hủy" if model=="" else "←   Chọn mẫu",974,51,200,back)
	notice = page._text("Nhập hoặc thả tệp JSON vào đây để thêm hình vào đúng nhóm.",100,613,18)
	var dialog := preload("res://scenes/ui/pattern_dialog.gd").new()
	dialog.name = "PatternFile"
	page.ui.add_child(dialog)
	dialog.imported.connect(import_file)
	dialog.report.connect(notice.set_text)
	if model=="":
		page._text("1 / 2     Chọn loại vật phẩm và hộp va chạm",100,115,19)
		for i in Catalog.CARVABLE.size():
			var kind: String = Catalog.CARVABLE[i]
			card(kind,kind,Catalog.LIST[kind][0],i,{})
		return
	page._text("2 / 2     "+Catalog.LIST[model][0]+"    ·    Chọn hình để bắt đầu đục",100,115,19)
	var shapes := [{"name":"Cơ bản","colored":false},{"name":"Trang trí","colored":true}]
	shapes.append_array(Files.list_for(model))
	var offset: int = page.pattern.offset
	# Tận dụng chiều cao khi mới có một hàng hình.
	if shapes.size()<=4: page._text("Bấm Lưu hình trong xưởng để thêm phiên bản của bạn vào đây.",100,538,18)
	for i in mini(8,shapes.size()-offset):
		var shape: Dictionary = shapes[offset+i]
		card("Shape"+str(offset+i),model,shape.name,i,shape,shapes.size()<=4)
	if offset>0: page._button("Prev","←",970,597,86,page.pick_pattern.bind(model,{},offset-8))
	if offset+8<shapes.size(): page._button("Next","→",1070,597,86,page.pick_pattern.bind(model,{},offset+8))

## Đưa người chơi đến nhóm tương ứng sau khi nhập thành công.
func import_file(shape: Dictionary) -> void:
	host.pick_pattern(shape.kind)
	host.carving.notice.text = "Đã thêm hình  ·  "+shape.name

## Hiển thị hộp chọn tệp của trang đang mở.
func open_file() -> void:
	host.ui.get_node("PatternFile").show_picker()

## Vẽ phôi thật từ lưới, gồm cả phần người chơi đã đục trong mẫu lưu.
func card(id: String, kind: String, title: String, index: int, shape: Dictionary, expanded := false) -> void:
	var width := 336 if expanded else 255
	var x := 98+index%4*(width+18)
	var y := 164+index/4*207
	var b: Button = host._button(id,"",x,y,width,host.pick_pattern.bind(kind,shape))
	b.size.y = 316 if expanded else 188
	b.tooltip_text = title
	var label: Label = host._text(title,x+6,y+(255 if expanded else 143),20)
	label.size.x = width-12
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var block := Block.new()
	if shape.has("bits"): block.restore(shape.bits)
	elif shape.get("colored",false): block.from_model(kind)
	else: block.preset(kind)
	var mesh := block.mesh_for(block.bits,kind,false,shape.get("colored",false))
	b.draw.connect(Icon.paint.bind(b,kind,Vector2(width/2.0,130 if expanded else 73),175.0 if expanded else 106.0,mesh))

## Lùi một bước mà không tiêu hao phôi.
func back() -> void:
	if model=="": host.close_carving()
	else: host.pick_pattern()

## Esc có cùng tác dụng với nút quay lại.
func key(code: Key) -> void:
	if code==KEY_ESCAPE: back()
