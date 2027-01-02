extends RefCounted
## Mã vật phẩm độc lập với thứ tự bảng xây. 16 mã mỗi nhóm để giữ loại khi chuyển ô.
const Catalog = preload("res://scripts/building/catalog.gd")
const Block = preload("res://scripts/building/carving.gd")
const DB = preload("res://scripts/inventory/item_database.gd")
static var TYPES := DB.MODEL_IDS.keys()
const BASE := 2000
const CUSTOM := 10000
var designs := {}
var meshes := {}

## Dùng chung mô hình cho biểu tượng, tay cầm và bóng đặt. Mã có thể tái sử dụng sau khi đặt.
func mesh(id: int) -> ArrayMesh:
	var model := kind(id)
	if model=="": return null
	if id<CUSTOM: return preload("res://scripts/building/furniture_mesh.gd").get_mesh(model,model in ["forge","lamp"])
	var data: Dictionary = designs.get(id,{})
	if data.is_empty(): return null
	if not meshes.has(id) or meshes[id].data!=data:
		var shape := Block.mesh_for(data.carving,model,model in ["forge","lamp"],data.get("decorated",false))
		meshes[id] = {"data":data,"mesh":shape}
	return meshes[id].mesh

## Gỡ lưới của vật đã rời kho sau khi giao dịch thành công.
func retain(slots: Array) -> void:
	designs = used(slots)
	for id in meshes.keys():
		if not designs.has(id): meshes.erase(id)

## Mã cố định dùng trong kho Sáng tạo. Khối đặc thường đã có trong danh mục voxel.
static func standard(kind: String) -> int:
	return BASE+int(DB.MODEL_IDS[kind]) if DB.MODEL_IDS.has(kind) and kind!="solid" else 0

## Giải mã loại để kho, biểu tượng và công cụ đặt cùng nhận ra món đồ.
static func kind(id: int) -> String:
	var i := (id-CUSTOM)%16 if id>=CUSTOM else id-BASE
	var model = DB.MODEL_IDS.find_key(i)
	if model==null or (model=="solid" and id<CUSTOM) or (model=="chest" and id>=CUSTOM): return ""
	return model

## Chỉ gộp các bản giống cả hình, loại, vật liệu và màu. Trả mã cũ hoặc cấp mã trống.
func code_for(design: Dictionary) -> int:
	for id in designs:
		if designs[id]==design: return id
	return allocate(design.model)

## Dành mã riêng cho từng bản đục. Không dùng chung dữ liệu giữa hai thế giới.
func allocate(model: String) -> int:
	var id := CUSTOM+int(DB.MODEL_IDS[model])
	while designs.has(id): id+=16
	return id

## Chỉ lưu các phôi còn trong kho, kể cả tay phụ. Không giữ bản sao của đồ đã đặt.
func used(slots: Array) -> Dictionary:
	var result := {}
	for stack in slots:
		if stack.x>=CUSTOM and designs.has(stack.x): result[stack.x] = designs[stack.x]
	return result

## Từ chối ghi hoặc nạp kho nếu mất dữ liệu hình, sai vật liệu hay sai mã.
func valid(slots: Array) -> bool:
	for stack in slots:
		if stack.x<CUSTOM: continue
		var data = designs.get(stack.x)
		if not data is Dictionary or data.get("model")!=kind(stack.x): return false
		if not Block.valid(data.get("carving")) or data.get("stock") not in [Catalog.Land.WOOD,Catalog.Land.PLANK]: return false
		if not data.get("decorated",false) is bool: return false
	return true
