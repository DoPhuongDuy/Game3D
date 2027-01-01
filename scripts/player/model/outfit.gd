extends RefCounted
## Quần áo nền và các lớp giáp mặc ngoài. Đơn vị là 1/48 chiều cao.
const Part = preload("res://scripts/player/model/voxel_part.gd")
const Look = preload("res://scripts/player/appearance.gd")
const LEATHER := Color("643a2b")
const TRIM := Color("935738")
const BOOT := Color("432936")
const GOLD := Color("e5ad5d")
const STEEL := Color("9298a1")


static func torso(p:Part, profile:Look) -> void:
	var cloth := Color(Look.CLOTH[profile.look.cloth])
	var shade := cloth.darkened(0.26)
	var chest: String = profile.gear.worn.chest
	var coat := cloth if chest=="" else (STEEL if chest=="steel" else TRIM)
	# Áo trong, giáp ngực, hai vạt xẻ, viền eo và khóa đồng.
	p.b(-5,17,-4,10,15,8,shade)
	p.b(-6,17,-4,12,5,9,cloth)
	p.b(-3,13,4,6,7,2,cloth)
	p.b(-2,13,5,4,6,1,cloth.lightened(0.12))
	p.b(-3,13,-6,6,6,2,shade)
	p.b(-6,23,-4,12,8,9,coat)
	p.b(-5,26,5,10,5,1,coat.lightened(0.12))
	p.b(-4,26,6,8,1,1,coat.darkened(0.08))
	for s in [-1,1]:
		var x := 4 if s>0 else -7
		p.b(x,15,-4,3,4,8,cloth)
		p.b(x,15,3,3,4,1,shade)
		p.b(x,19,-5,3,2,10,coat.darkened(0.12))
		p.b(x,18,4,2,3,2,coat.lightened(0.18))
		p.b(5 if s>0 else -6,23,5,1,5,1,coat.darkened(0.20))
	p.b(-6,21,-5,12,2,11,LEATHER)
	p.b(-6,22,5,12,1,1,TRIM)
	p.b(-2,21,6,4,2,1,GOLD)
	p.b(-1,21,6,2,1,1,BOOT)
	p.b(-6,19,5,3,3,2,LEATHER)
	p.b(-6,21,6,3,1,1,TRIM)
	p.b(-5,20,7,1,1,1,GOLD)
	# Cổ áo vải quấn quanh hai vai và nếp khăn sau lưng.
	p.b(-7,31,-5,14,2,10,shade)
	p.b(-6,32,-6,12,2,12,cloth)
	p.b(-5,31,5,10,1,1,cloth.lightened(0.18))
	p.b(-4,30,5,8,1,2,shade)
	p.b(-3,30,6,6,1,1,cloth)
	for side in [-1,1]:
		var shoulder_x := 6 if side==1 else -9
		p.b(shoulder_x,32,-4,3,1,8,cloth)
		p.b(shoulder_x,32,3,3,1,2,cloth.lightened(0.15))
		p.b(shoulder_x,31,4,2,1,1,shade)
		p.b(4 if side>0 else -6,31,5,2,1,1,cloth)
		p.b(5 if side>0 else -6,32,5,1,1,1,cloth.lightened(0.24))
	p.b(-5,27,-6,10,5,2,shade)
	if profile.look.style==1:
		p.b(-6,18,-7,12,11,2,cloth)
		p.b(-5,14,-7,10,6,2,shade)
		p.b(-4,13,-7,8,2,2,cloth)
	elif profile.look.style==2:
		p.b(-5,21,-9,10,9,4,TRIM)
		p.b(-5,26,-10,10,3,2,LEATHER)
		p.b(-1,25,-10,2,2,1,GOLD)
	# Không đeo dây chuyền thì chỉ có huy hiệu hình thoi trên giáp thép.
	if profile.gear.worn.neck!="":
		for i in 4:
			for x in [-4+i,3-i]: p.b(x,30-i,7,1,1,1,GOLD)
		p.b(-2,25,7,4,3,1,GOLD)
		p.b(-1,25,8,2,3,1,Color("1cdec3") if profile.gear.worn.neck=="jade" else Color("eb4962"))
	elif chest=="steel":
		p.b(-2,27,6,4,2,1,Color("e7d8b3"))
		p.b(-1,26,6,2,4,1,Color("fff2cf"))


## Chân quay ở hông Y=18. Đế, gót, mũi ủng và dây đai cùng đi theo chân.
static func leg(p:Part, side:int) -> void:
	p.b(-3,-17,-3,6,17,6,Color("483343"))
	p.b(-3,-17,-3,6,9,6,LEATHER)
	p.b(-3,-18,-3,6,1,8,BOOT)
	p.b(-3,-17,2,6,2,3,TRIM)
	p.b(-3,-15,2,6,1,2,LEATHER)
	for y in [-14,-10]:
		p.b(-3,y,-3,6,1,7,TRIM)
		p.b(2 if side>0 else -3,y,4,1,1,1,GOLD)
	p.b(-2,-12,3,4,4,1,LEATHER)
	p.b(-3,-9,-3,6,1,7,TRIM)
	p.b(-2,-8,3,4,1,1,TRIM)


## Khớp vai Y=30, tâm nắm tay ở Y=19. Nhẫn và vòng bám đúng tay.
static func arm(p:Part, profile:Look, side:int) -> void:
	var cloth := Color(Look.CLOTH[profile.look.cloth])
	var skin := Color(Look.SKIN[profile.look.skin])
	var chest: String = profile.gear.worn.chest
	p.b(-2,-12,-2,4,13,4,cloth.darkened(0.25))
	p.b(-2,-4,-2,4,4,5,cloth)
	p.b(-2,-12,-2,4,3,5,skin)
	p.b(-1,-11,3,2,2,1,skin.lightened(0.08))
	p.b(-2,-9,-2,4,5,5,LEATHER)
	for y in [-9,-6]:
		p.b(-2,y,-3,4,1,6,TRIM)
		p.b(-2,y,3,1,1,1,GOLD)
	if chest!="":
		var plate := STEEL if chest=="steel" else TRIM
		p.b(-3,-2,-3,6,4,6,plate)
		p.b(-2,2,-2,4,1,5,plate.lightened(0.19))
		p.b(-3,0,-3,6,1,7,plate.lightened(0.25))
		p.b(-2,1,3,4,1,1,plate.lightened(0.13))
		p.b(-1,1,4,2,1,1,plate.lightened(0.32))
		p.b(-2,-2,3,4,1,1,plate.darkened(0.2))
		p.b(-1,-2,3,2,1,1,GOLD)
	if side==-1 and profile.gear.worn.wrist!="":
		p.b(-3,-9,-3,6,1,6,GOLD)
		p.b(-1,-9,3,2,1,1,Color("47dfbf"))
	if side==-1 and profile.gear.worn.finger!="":
		p.b(-2,-11,3,2,1,1,Color("ffdd67"))
		p.b(-2,-11,4,1,1,1,Color("359ae0"))
