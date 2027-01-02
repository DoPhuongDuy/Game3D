extends RefCounted

## Từ Xưởng đá của Đảo Mây. Plot lưu cùng vật thể, không dùng tệp đá riêng.
# 16³ vị trí, mỗi vị trí một bit. Tám vị trí nằm trong cùng một byte.
const N := 16
const TOTAL := N * N * N
const BYTES := TOTAL >> 3
var bits := PackedByteArray()
var count := TOTAL

## Khởi tạo bằng một khối đặc.
func _init():
	reset()

## 255 có cả tám bit bằng 1. Làm đầy lại tất cả các ô.
func reset():
	bits.resize(BYTES)
	bits.fill(255)
	count = TOTAL

## Đổi tọa độ 3D sang số thứ tự bit. X thay đổi nhanh nhất.
func index(p: Vector3i) -> int:
	return p.x + N * (p.y + N * p.z)

## Chọn byte bằng phép chia 8 và chọn bit bằng phần dư.
func solid(p: Vector3i) -> bool:
	if p[p.min_axis_index()] < 0 or p[p.max_axis_index()] >= N:
		return false
	var i := index(p)
	return (bits[i >> 3] & (1 << (i & 7))) != 0

## Xóa đúng một bit. Giữ ô cuối để luôn có mục tiêu đục.
func chip(p: Vector3i) -> bool:
	if count <= 1 or not solid(p):
		return false
	var i := index(p)
	bits[i >> 3] &= ~(1 << (i & 7))
	count -= 1
	return true

## Kiểm tra số byte và đếm bit trước khi thay hình hiện tại.
func restore(data: PackedByteArray) -> bool:
	if data.size() != BYTES:
		return false
	var n := 0
	for b in data:
		while b != 0:
			# Mỗi vòng loại một bit đang bật trong biến đếm tạm.
			b &= b - 1
			n += 1
	if n == 0:
		return false
	bits = data.duplicate()
	count = n
	return true


## Bật lại một ô đã khoét. Trả false cho giao diện nếu nằm ngoài biên hoặc đã đặc.
func fill(p: Vector3i) -> bool:
	if p[p.min_axis_index()]<0 or p[p.max_axis_index()]>=N or solid(p): return false
	var i := index(p)
	bits[i >> 3] |= 1 << (i & 7)
	count += 1
	return true

## Tạo hình trên lưới 16³. Tên mẫu cũng là loại vật thể mà Furniture dùng để gắn va chạm.
func preset(kind: String, steps := 2) -> void:
	reset()
	if kind=="solid": return
	for z in N:
		for y in N:
			for x in N:
				var keep := false
				match kind:
					"stairs": keep = y < roundi(ceilf((z+1)*steps/16.0)*N/steps)
					"chair": keep = y in [7,8] or (z<2 and y>8) or (y<7 and (x<3 or x>12) and (z<3 or z>12))
					"table":
						# Mặt bàn cao 14/16 ô và bốn chân lùi vào một ô nhỏ.
						keep = y in [12,13] or (y<12 and x in [1,2,13,14] and z in [1,2,13,14])
					"shelf":
						keep = z>=2 and z<14 and (z==2 or x<2 or x>=14 or y in [0,1,7,8,14,15])
					"door":
						# Cánh tựa mép trước, có đai ngang và tay nắm ở phía đối diện bản lề.
						keep = z in [1,2] or (z in [0,3] and y in [1,8,14]) or (x in [12,13] and y==6 and z<4)
					"window":
						keep = z>=6 and z<10 and (x in [0,1,7,8,14,15] or y in [0,1,7,8,14,15])
					"fence":
						keep = (x>=6 and x<10 and z>=6 and z<10) or (z in [7,8] and y in [4,5,11,12])
				if not keep: chip(Vector3i(x,y,z))

## Trả kích thước phôi cho xưởng và thế giới. Cửa cao hai ô, rào cao theo hộp gốc.
static func dimensions(kind: String) -> Vector3:
	if kind=="door": return Vector3(1,2,1)
	if kind=="bed": return Vector3(1,1,2)
	if kind=="lamp": return Vector3(1,1.5625,1)
	if kind=="fence": return Vector3(1,1.24,1)
	return Vector3.ONE

## Đồng bộ hình với hộp cánh cửa khi mở. Bóng đặt và vật đã đặt dùng cùng phép biến đổi.
static func pose(kind: String, opened: bool) -> Transform3D:
	if kind=="door" and opened:
		return Transform3D(Basis(Vector3.UP,PI/2)*Basis.from_scale(Vector3(1,2,0.5)),Vector3(-0.25,0,0))
	return Transform3D(Basis.from_scale(dimensions(kind)),Vector3.BACK*0.5 if kind=="bed" else Vector3.ZERO)

## Đọc bản đục từ kho. Từ chối dữ liệu sai trước khi xây lưới hoặc ghi lại.
static func valid(data: Variant) -> bool:
	return data is PackedByteArray and data.size()==BYTES and data.count(0)<BYTES

## Tạo phôi trang trí theo các hộp màu của mẫu trong bảng xây cũ.
func from_model(kind: String) -> void:
	var colors := sample(kind,true)
	reset()
	for i in TOTAL:
		if colors[i].a==0: chip(Vector3i(i%16,(i/16)%16,i/256))

## Tái tạo màu từ loại mẫu để chỉ cần lưu các bit đã đục.
static func sample(kind: String, on: bool) -> PackedColorArray:
	return preload("res://scripts/building/furniture_mesh.gd").new().sample(kind,dimensions(kind),on and kind in ["lamp","forge"])

## Dựng lưới màu gỗ dùng chung cho bàn đục, bóng và vật đã đặt.
static func mesh_for(data: PackedByteArray, kind: String, opened := false, decorated := false) -> ArrayMesh:
	var colors := sample(kind,opened) if decorated else PackedColorArray()
	return preload("res://scripts/building/carving_mesh.gd").build_mesh(data,N,Color("d58a48"),pose(kind,opened),colors)
