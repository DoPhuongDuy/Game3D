extends RefCounted
## Cơ sở dữ liệu tĩnh dùng chung. Mã đã phát hành không thay đổi khi đổi tên hay sắp lại UI.
const DATA = preload("res://data/items.tres")
static var GEAR_IDS: Dictionary = DATA.gear_ids
## Chỉ số thấp cũng là mã kiểu trong bản đục cũ. Không dùng lại số 10 cho vật khác.
static var MODEL_IDS: Dictionary = DATA.model_ids
const WOOD := preload("res://scripts/voxel/blocks/go.gd").ID
const STONE := preload("res://scripts/voxel/blocks/da.gd").ID
const PLANK := preload("res://scripts/voxel/blocks/van.gd").ID
const GRASS := preload("res://scripts/voxel/blocks/co.gd").ID
const ORE := 3000
const IRON := 3001
const FIBER := 3002
const CLOTH := 3003
const FOOD := 3004
const SEAL := 3005
## Dữ liệu món ngoài voxel và trang bị. Icon dùng bảng màu ItemIcon giống các món cũ.
static var GOODS: Dictionary = DATA.goods
## Công cụ xác định hành vi bằng mã lưu. Tay không cần ba lần chạm, cuốc cần một.
static var TOOLS: Dictionary = DATA.tools
