extends RefCounted
## Cuốc có cùng gốc cầm với kiếm để dùng chung hoạt ảnh vung tay.
const Part = preload("res://scripts/player/model/voxel_part.gd")


static func draw(p:Part) -> void:
	p.b(-1,-15,-1,2,20,2,Color("8d5430"))
	p.b(-1,-3,-1,2,6,2,Color("432735"))
	p.b(-6,-15,-1,12,2,2,Color("abb6c2"))
	p.b(-2,-16,-2,4,4,4,Color("4b6370"))
	p.b(-1,-15,2,2,2,1,Color("e9b545"))
	for s in [-1,1]:
		p.b(5 if s>0 else -7,-14,-1,2,2,2,Color("81919d"))
		p.b(7 if s>0 else -8,-13,-1,1,3,2,Color("e0ecf4"))
