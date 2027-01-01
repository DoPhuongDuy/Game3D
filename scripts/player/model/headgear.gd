extends RefCounted
## Mũ có gốc ở cổ, thay riêng phần đỉnh tóc. Giới hạn chiều cao là 14 ô.
const Part = preload("res://scripts/player/model/voxel_part.gd")


static func draw(p:Part,id:String) -> void:
	if id=="sun_hat":
		p.b(-8,9,-7,16,1,15,Color("c47325"))
		p.b(-7,10,-7,14,1,14,Color("ffc04a"))
		p.b(-6,11,-6,12,2,12,Color("e99833"))
		p.b(-6,11,-6,12,1,12,Color("ae4330"))
		p.b(-5,13,-5,10,1,10,Color("ffcd5d"))
	elif id=="steel_helm":
		var steel := Color("788c9d")
		p.b(-7,9,-7,14,2,14,steel)
		p.b(-6,11,-6,12,2,12,steel.lightened(0.18))
		p.b(-4,13,-4,8,1,8,steel)
		p.b(-7,9,-7,14,1,14,Color("34465b"))
		p.b(-1,7,6,2,4,1,Color("eabb6b"))
		for x in [-7,6]:
			p.b(x,4,-5,1,6,10,steel)
			p.b(x,4,3,1,3,2,Color("dbb16a"))
