extends RefCounted
## Trang công thức chạy trên CanvasLayer tạm dừng. Không giữ bản sao số dư qua giao dịch.
const Craft = preload("res://scripts/inventory/crafting.gd")
const Items = Craft.Items
const Icon = preload("res://scenes/ui/stack_icon.gd")
const PAGE := 6
var host
var index := 0
var batches := 1
var message := ""

## Dựng lại các thẻ dựa vào kho thật mỗi khi chọn công thức hoặc đổi số lượt.
func build(page) -> void:
	host = page
	var store = page.valley.tool.storage
	var slots: Array = store.bag.slots
	var forge := Craft.near_forge(store.world,page.valley.player.position)
	page._panel(Rect2(0,0,1280,720),Color("092729cc"),0)
	page._panel(Rect2(54,40,1172,640),page.PAPER,22)
	page._text("Chế tạo",96,69,36)
	page._text("Lò rèn đang nóng" if forge else "Lò rèn ở xa hoặc chưa bật",300,86,17)
	page._button("CloseItems","Esc   Đóng",1038,64,146,page.close_items)
	var start := index/PAGE*PAGE
	page._text("CÔNG THỨC",96,149,16)
	for i in range(start,mini(start+PAGE,Craft.RECIPES.size())):
		card(i,i-start)
	page._button("Previous","←",96,573,94,choose.bind(start-PAGE if start>0 else (Craft.RECIPES.size()-1)/PAGE*PAGE))
	page._button("Next","→",587,573,94,choose.bind((start+PAGE)%Craft.RECIPES.size() if start+PAGE<Craft.RECIPES.size() else 0))
	page._text("Trang %d / %d" % [index/PAGE+1,ceili(Craft.RECIPES.size()/float(PAGE))],327,586,20)
	# Hiện đủ chi phí, sản lượng và điều kiện lò trước khi xác nhận.
	var recipe: Array = Craft.RECIPES[index]
	var result := Craft.plan(slots,index,batches,forge)
	page._panel(Rect2(722,149,460,480),page.INK,18)
	page._text(Items.title(recipe[0])+"   × "+str(batches*recipe[1]),750,172,26,page.PAPER)
	page._text(recipe[3]+("   ·   Lò rèn" if recipe[4] else "   ·   Làm tay"),750,217,17,Color("a4ddc3"))
	page._text("NGUYÊN LIỆU",750,269,15,page.PAPER)
	page._text("CÓ / CẦN",1044,269,15,page.PAPER)
	var y := 306
	for id in recipe[2]:
		var have := Craft.Stacks.count(slots,id,Craft.Bag.PACK)
		var need: int = recipe[2][id]*batches
		page._text(Items.title(id),750,y,20,page.PAPER)
		page._text("%d / %d" % [have,need],1044,y,20,Color("b6efd2") if have>=need else Color("ffad94"))
		y+=39
	page._text("Số lượt",750,422,18,page.PAPER)
	page._button("Fewer","−",907,405,61,change.bind(-1))
	page._text(str(batches),996,418,22,page.PAPER)
	page._button("More","+",1060,405,75,change.bind(1))
	page._text(message if message!="" else result.error,750,480,17,page.HONEY)
	page._button("Make","Chế tạo",750,538,400,make,true)

## Mỗi nút có biểu tượng dùng chung với kho. Tên chỉ dùng để vẽ, index trỏ vào công thức.
func card(i: int, slot: int) -> void:
	var recipe: Array = Craft.RECIPES[i]
	var x := 96+slot%3*198
	var y := 185+slot/3*178
	var b: Button = host._button("Recipe"+str(i),"",x,y,188,choose.bind(i),index==i)
	b.size.y = 163
	b.draw.connect(Icon.paint.bind(b,recipe[0],Vector2(94,58),65.0))
	var title: Label = host._text(Items.title(recipe[0]),x,y+104,18)
	title.size.x = 188
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var caption: Label = host._text("Lò rèn" if recipe[4] else "Làm tay",x,y+131,14,Color("436359"))
	caption.size.x = 188
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

## Chọn công thức mới luôn bắt đầu từ một lượt.
func choose(i: int) -> void:
	index = i
	batches = 1
	change(0)

## Đổi số lượt rồi tính lại chi phí từ công thức gốc.
func change(delta: int) -> void:
	batches = clampi(batches+delta,1,64)
	message = ""
	host._build()

## Gửi lệnh cho Crafting. Nếu lỗi, giao diện vẫn ở công thức cũ.
func make() -> void:
	message = Craft.make(host.valley.tool.storage,index,batches,host.valley.player.position)
	if message=="": message = "Đã nhận %d × %s" % [batches*Craft.RECIPES[index][1],Items.title(Craft.RECIPES[index][0])]
	host._build()
