extends RefCounted
## Tọa độ logic. Một đơn vị Godot ứng với một cạnh block trong bản thử.
## Chunk rộng 16, cao 16, sâu 16. Mỗi cột gồm hai tầng, thung lũng có 64 × 64 cột, Năm lục địa có 640 × 640 cột.
const CHUNK := 16
const WIDTH := 1024
const HEIGHT := 32
const LEVELS := HEIGHT / CHUNK
const SEA := 6
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")

## Bí danh để bộ sinh địa hình không cần nhớ ID số. ID gốc ở từng lớp con.
const AIR = preload("res://scripts/voxel/blocks/khong_khi.gd").ID
const GRASS = preload("res://scripts/voxel/blocks/co.gd").ID
const SAVANNA = preload("res://scripts/voxel/blocks/co_savan.gd").ID
const SOIL = preload("res://scripts/voxel/blocks/dat.gd").ID
const ROCK = preload("res://scripts/voxel/blocks/da.gd").ID
const SAND = preload("res://scripts/voxel/blocks/cat.gd").ID
const WOOD = preload("res://scripts/voxel/blocks/go.gd").ID
const PLANK = preload("res://scripts/voxel/blocks/van.gd").ID
const LEAVES = preload("res://scripts/voxel/blocks/la.gd").ID
const PINE = preload("res://scripts/voxel/blocks/la_thong.gd").ID
const AMBER = preload("res://scripts/voxel/blocks/la_vang.gd").ID
const RED = preload("res://scripts/voxel/blocks/la_do.gd").ID
const PATH = preload("res://scripts/voxel/blocks/duong_mon.gd").ID
const ICE = preload("res://scripts/voxel/blocks/bang.gd").ID
const SNOW = preload("res://scripts/voxel/blocks/tuyet.gd").ID
const MOSS = preload("res://scripts/voxel/blocks/reu.gd").ID
