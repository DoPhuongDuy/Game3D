extends RefCounted
## Đầu hướng về +Z. Tọa độ cục bộ tính từ cổ, cao tối đa 14 ô.
## Từng lớp tóc và râu dùng chung màu gốc để tất cả kiểu tóc đều nhuộm được.
const Part = preload("res://scripts/player/model/voxel_part.gd")
const Look = preload("res://scripts/player/appearance.gd")


static func draw(p: Part, profile: Look) -> void:
	var data := profile.look
	var skin := Color(Look.SKIN[data.skin])
	var hair := Color(Look.HAIR[data.hair])
	var dark := hair.darkened(0.27)
	var shine := hair.lightened(0.14)
	p.b(-5,0,-5,10,10,10,skin)
	p.b(-6,2,-5,12,8,9,skin)
	p.b(-5,1,-4,10,8,9,skin)
	p.b(-3,-2,-3,6,3,6,skin.darkened(0.1))
	for s in [-1,1]:
		var eye := 2 if s>0 else -3
		p.b(eye,5,4,1,2,1,Color("243347"))
		p.b(eye,5,4,1,1,1,Color("376581"))
		p.b(eye-1,8,4,2,1,1,dark)
		p.b(5 if s>0 else -6,3,1,1,3,3,skin.darkened(0.07))
		p.b(eye,4,4,2,1,1,skin.lerp(Color("b34b37"),0.22))
	p.b(-1,4,5,2,1,1,skin.darkened(0.08))
	p.b(-1,2,5,2,1,1,Color("a75a48"))
	# Nuôi râu phủ cằm, hai bên mai và mép trên.
	if data.beard:
		p.b(-5,0,-4,10,2,9,dark)
		p.b(-6,2,-4,12,2,8,dark)
		p.b(-4,0,4,8,3,2,hair)
		p.b(-3,-1,5,6,2,2,dark)
		p.b(-2,0,6,4,3,1,hair)
		p.b(-3,3,5,6,1,2,shine)
		p.b(-1,2,6,2,1,1,dark)
		p.b(-3,0,6,1,3,1,hair.lightened(0.04))
		p.b(2,1,6,1,2,1,shine)
		p.b(-1,-1,6,2,1,1,hair)
		for x in [-5,4]:
			p.b(x,1,4,1,4,2,dark)
			p.b(x,1,3,1,2,2,hair)
	# Gáy và tóc mai. Mũ che đỉnh đầu nhưng không xóa lựa chọn kiểu tóc.
	p.b(-6,2,-6,12,9,4,dark)
	p.b(-5,1,-6,10,5,3,hair)
	for x in [-6,5]:
		p.b(x,5,-4,1,6,9,hair)
		p.b(x,4,3,1,4,2,dark)
		p.b(x,3,-5,1,3,4,shine)
	if data.cut==1:
		p.b(-4,4,-7,8,7,2,hair)
		p.b(-2,3,-9,4,7,3,shine)
		p.b(-2,-1,-10,4,6,3,hair)
		p.b(-2,5,-9,4,1,3,Color("f6b749"))
	if profile.gear.worn.head != "":
		p.b(-6,9,-6,12,2,11,hair)
		p.b(-5,8,4,3,2,2,hair)
	else:
		p.b(-6,9,-6,12,3,12,hair)
		p.b(-5,12,-5,10,1,9,shine)
		# Các lọn so le tạo đường chân tóc và đỉnh tóc không phẳng.
		for i in 6:
			var x := i*2-6
			var low: int = [9,8,9,10,9,8][i] if data.cut==0 else [9,9,8,9,10,9][i]
			var top: int = [12,13,14,13,14,12][i]
			var col := hair.lightened([0.07,0.18,0.0,0.12,0.04,0.1][i])
			if data.cut==2: low=10
			p.b(x,low,4,2,top-low,2+i%2,col)
			p.b(x,11,-4+i%2,2,top-11,9,col)
			p.b(x,low,5+i%2,1,1,1,dark)
		# Phần tóc sau chải ngang, phủ bớt rãnh sâu giữa các lọn trước.
		p.b(-5,12,-5,10,1,7,hair)
		p.b(-4,13,-3,7,1,5,hair.lightened(0.07))
		p.b(1,12,3,3,2,2,hair)
		p.b(-4,11,5,3,2,2,hair.lightened(0.08))
		if data.cut==0:
			p.b(1,10,5,3,2,2,hair)
			p.b(1,11,7,2,1,1,shine)
			p.b(-5,10,5,2,1,2,dark)
			p.b(-4,9,6,1,2,1,hair)
			p.b(5,8,2,2,3,3,hair)
			p.b(6,11,-2,1,1,5,shine)
		if data.cut==1:
			p.b(-3,5,-9,6,6,4,hair)
			for x in [-6,5]:
				p.b(x,2,3,1,8,3,hair)
				p.b(x,0,4,1,5,1,shine)
		for x in [-7,6]:
			p.b(x,7,-4,1,4,5,hair)
			p.b(x,9,1,1,3,3,shine)
	if profile.gear.worn.ears=="earrings":
		for x in [-7,6]:
			p.b(x,2,3,1,2,1,Color("fab844"))
			p.b(x,1,3,1,1,1,Color("63ddd1"))
