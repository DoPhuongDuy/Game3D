extends RefCounted
## Bảng màu chung. Mỗi file vật phẩm chứa các hàng pixel, dấu chấm là trong suốt.
const COLORS := {
	"#":"152a38","w":"fff9dd","y":"ffda59","o":"da8e34","z":"aa5a2b",
	"s":"c0dae4","g":"8097ac","k":"455674","t":"ea9d59","b":"995236","d":"582e30",
	"c":"84ffe1","e":"1dd4aa","f":"118975","p":"ff9e91","r":"f94d5c","m":"aa2c4c",
	"l":"5ac6ff","n":"436ce3"
}


## Vẽ ở kích thước nguyên để giữ cạnh pixel sắc nét khi đổi cỡ ô.
static func paint(canvas: Control, rows: Array, center: Vector2, scale: int) -> void:
	var origin := center-Vector2(8,rows.size()*0.5)*scale
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var code := row[x]
			if code!=".":
				canvas.draw_rect(Rect2(origin+Vector2(x,y)*scale,Vector2.ONE*scale),Color(COLORS[code]))
