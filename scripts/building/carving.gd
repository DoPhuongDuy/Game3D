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

## Tạo phôi từ mẫu. 0 giữ khối đặc, -1 tạo ghế, số dương là số bậc nhìn thấy.
func preset(steps: int) -> void:
	reset()
	for z in N:
		for y in N:
			for x in N:
				var keep := true
				if steps>0:
					keep = y < roundi(ceilf((z+1)*steps/16.0)*N/steps)
				elif steps==-1:
					# Mặt ghế, lưng và bốn chân.
					keep = y in [7,8] or (z<2 and y>8) or (y<7 and (x<3 or x>12) and (z<3 or z>12))
				if not keep: chip(Vector3i(x,y,z))

## Đọc bản đục từ kho. Từ chối dữ liệu sai trước khi xây lưới hoặc ghi lại.
static func valid(data: Variant) -> bool:
	return data is PackedByteArray and data.size()==BYTES and data.count(0)<BYTES

## Dựng lưới màu gỗ dùng chung cho bàn đục, bóng và vật đã đặt.
static func mesh_for(data: PackedByteArray) -> ArrayMesh:
	return preload("res://scripts/building/carving_mesh.gd").build_mesh(data,N,Color("d58a48"))
