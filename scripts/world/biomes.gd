extends RefCounted
## Mã 1–20 cố định theo danh sách thiết kế. Tên và màu chỉ dùng cho giao diện.
enum Kind { NONE, PLAINS, FLOWERS, TEMPERATE, ANCIENT, PINE, JUNGLE, BAMBOO,
	SAVANNA, DESERT, OASIS, SWAMP, MANGROVE, TUNDRA, SNOW_FOREST, GLACIER,
	ROCKY, ALPINE, BEACH, SHALLOW, DEEP }
const NAMES := ["","Đồng bằng","Đồng hoa","Rừng ôn đới","Rừng cổ thụ","Rừng thông",
	"Rừng nhiệt đới","Rừng tre","Savan","Sa mạc","Ốc đảo","Đầm lầy","Rừng ngập mặn",
	"Lãnh nguyên","Rừng tuyết","Vùng băng","Núi đá","Đồng cỏ núi cao","Bãi biển","Biển nông","Biển sâu"]
const COLORS := ["000000","a3ce75","ef9dad","539752","285e3a","24756a",
	"087f44","8ab637","c7a741","f3c477","3ae9ac","78804b","277c72",
	"b7a6a1","dcece8","88d8fb","85777a","c6dc95","ffe5a1","268693","123f4e"]

## Đọc màu theo cùng mã mà bộ sinh địa hình trả về.
static func color(id: int) -> Color:
	return Color(COLORS[id])
