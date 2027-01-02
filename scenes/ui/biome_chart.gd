extends RefCounted
## Ảnh nền và danh sách điểm lấy mẫu cho bản đồ P. Không giữ tham chiếu vào thế giới.
const Atlas = preload("res://scripts/world/continents.gd")
const Bio = Atlas.Biomes
const SIDE := 512
const STEP := Atlas.SIZE/SIDE
var texture: ImageTexture
var sites := {}
var pixels := PackedByteArray()

## Tạo ảnh từ cùng dữ liệu với chunk, không sinh mesh hoặc nạp vật thể.
func _init(atlas: Atlas) -> void:
	var img := Image.create(SIDE,SIDE,false,Image.FORMAT_RGB8)
	pixels.resize(SIDE*SIDE)
	for id in range(1,Bio.NAMES.size()): sites[id] = PackedVector2Array()
	for z in SIDE:
		for x in SIDE:
			var pos := Vector2i(x,z)*STEP
			var data := atlas.sample(pos.x,pos.y)
			var id := data.x
			sites[id].append(Vector2(pos))
			pixels[z*SIDE+x] = id
			var color := Bio.color(id)
			# Phân biệt bậc cao độ trong cùng vùng và tô mặt nước của hồ nhỏ.
			if data.y<Atlas.LAND and id==Bio.Kind.OASIS:
				color = Color("49bfe1")
			elif id==Bio.Kind.SHALLOW:
				color = color.lightened(0.13 if data.y==4 else 0.0)
			elif id!=Bio.Kind.DEEP:
				color = color.lightened(clampf((data.y-8)*0.014,-0.07,0.25))
			img.set_pixel(x,z,color)
	texture = ImageTexture.create_from_image(img)

## Chọn mốc gần người chơi, ưu tiên điểm nằm trong vùng rộng thay vì ô đơn lẻ.
func marker(id: int, player: Vector2i) -> Vector2i:
	var best := INF
	var chosen := Vector2i.ZERO
	for site: Vector2 in sites[id]:
		var d := site.distance_to(Vector2(player))
		if d>=best: continue
		var i := int(site.y)/STEP*SIDE+int(site.x)/STEP
		for offset in [-SIDE,SIDE,-1,1]:
			if i+offset<0 or i+offset>=pixels.size() or pixels[i+offset]!=id: d+=120.0
		if d<best:
			chosen = Vector2i(site)
			best = d
	return chosen

## Làm tối các vùng khác để thấy cả những mảnh nhỏ của biome đã chọn.
func mask(id: int) -> ImageTexture:
	var img := Image.create(SIDE,SIDE,false,Image.FORMAT_RGBA8)
	img.fill(Color("06212bbb"))
	for site: Vector2 in sites[id]:
		img.set_pixel(int(site.x)/STEP,int(site.y)/STEP,Color.TRANSPARENT)
	return ImageTexture.create_from_image(img)
