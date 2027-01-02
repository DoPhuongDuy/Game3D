extends RefCounted
## Mỗi hàng gồm thời điểm, góc eo XYZ, góc vai phải XYZ, cổ tay X, tay trái (vung vai, dang vai, gập khuỷu),
## độ chùng gối và góc bước. Góc theo độ, +Z là phía trước, -X là bên cầm kiếm.
## ActionMotion nội suy các hàng này. Eo dẫn hướng, tay mở ra ngoài thân.
const CONTACT := 0.5

## Dựng hai đoạn chân dài 9 ô từ hông đến bàn chân trụ. Đầu ra là góc đùi
## và gối tương đối. Khi dịch hông, đùi đổi góc để chân trụ giữ vị trí.
static func plant(step: float, hip_drop: float, shift: float) -> Vector2:
	var reach := 18.0*sin(step)+shift
	var height := 18.0-hip_drop
	# Chừa độ dày phần mũi giày khi gót nhấc lên ở chân sau.
	var tilt := atan2(reach,height)
	var sole := 2.5*absf(sin(tilt))
	height -= sole
	var half_knee := acos(clampf(Vector2(reach,height).length()/18.0,0.0,1.0))
	return Vector2(atan2(reach,height)-half_knee,2.0*half_knee)


## Tính góc eo tương đối với ngực theo pha đòn. Hông dẫn lúc đạp chân,
## vai vượt hông khi hãm và đầu giữ hướng nhìn về mục tiêu.
static func waist_angle(index: int, phase: float, chest: Vector3) -> Vector3:
	var side := -1.0 if index==1 else 1.0
	var drive := smoothstep(0.29,0.46,phase)*(1.0-smoothstep(0.46,0.61,phase))
	return Vector3(-chest.x*0.54,-chest.y*0.44+side*drive*0.21,-chest.z*0.65)

## Vai trái đổi hướng trước cẳng tay. Nội suy theo thời gian riêng để tay
## đối trọng không giật theo gia tốc lưỡi kiếm. Tay mang đồ giữ khoảng cách với ngực.
static func counter_arm(rig, a: Array, b: Array, phase: float, carrying: bool) -> void:
	var rest := Vector3(-7,7,-18)
	var start: Vector3 = a[4] if a[4] is Vector3 else rest
	var finish: Vector3 = b[4] if b[4] is Vector3 else rest
	var u := inverse_lerp(float(a[0]),float(b[0]),phase)
	var shoulder := start.lerp(finish,smoothstep(0.0,1.0,u))
	var elbow := lerpf(start.z,finish.z,smoothstep(0.14,1.0,u))
	# Thu bớt biên độ khi cầm khiên, vẫn đưa tay ra trước lúc lấy đà.
	if carrying:
		shoulder.x *= 0.63
		shoulder.y *= 0.82
		elbow = lerpf(-20.0,elbow,0.65)
	rig.aim("arm_l",Vector3(deg_to_rad(shoulder.x),0,deg_to_rad(shoulder.y)))
	rig.aim("fore_l",Vector3(deg_to_rad(elbow),0,0))


## Mở thêm cổ tay ngoài sườn trái khi chém hết đà hoặc chuẩn bị chém trả.
## Trả về 0 ngay trước nhịp trúng và khi thu kiếm để lưỡi không quét qua ngực.
static func wrist_sweep(index: int, phase: float) -> float:
	if index==0:
		return deg_to_rad(23.0)*smoothstep(0.50,0.65,phase)*(1.0-smoothstep(0.73,0.88,phase))
	if index==1:
		return deg_to_rad(23.0)*smoothstep(0.15,0.31,phase)*(1.0-smoothstep(0.37,0.50,phase))
	return 0.0


const CUTS := [
	# Chém thuận. Dồn lực lên chân sau, xoay hông trước khi duỗi kiếm qua giữa.
	[
		[0.24,Vector3(-10,-58,12),Vector3(-97,-25,-16),-24,Vector3(-41,28,-37),1.8,-12],
		[0.33,Vector3(-15,-78,16),Vector3(-106,-28,-19),-26,Vector3(-58,32,-30),2.7,-15],
		[0.38,Vector3(-4,-55,11),Vector3(-101,-30,-18),-24,Vector3(-45,40,-46),3.0,-4],
		[0.50,Vector3(26,14,-7),Vector3(-90,11,-5),-2,Vector3(24,48,-34),2.4,24],
		[0.64,Vector3(33,81,-17),Vector3(-74,35,-7),9,Vector3(45,33,-14),3.2,30],
		[0.73,Vector3(27,86,-14),Vector3(-73,37,-7),8,Vector3(36,27,-18),3.0,28],
		[0.83,Vector3(16,49,-7),Vector3(-70,20,-9),-16,Vector3(8,19,-29),1.8,18]
	],
	# Chém trả. Đưa tay ra trước rồi mới vòng sang trái để tránh ngực và khiên.
	[
		[0.17,Vector3(6,41,-3),Vector3(-70,9,-12),-25,Vector3(14,24,-26),1.2,10],
		[0.31,Vector3(32,86,-16),Vector3(-74,37,-7),6,Vector3(43,34,-15),2.7,19],
		[0.37,Vector3(29,68,-12),Vector3(-77,33,-7),5,Vector3(32,46,-24),3.0,14],
		[0.50,Vector3(20,12,6),Vector3(-92,12,-5),-5,Vector3(-10,55,-44),2.3,-16],
		[0.65,Vector3(-10,-72,16),Vector3(-109,-26,-18),-18,Vector3(-59,35,-32),2.6,-26],
		[0.74,Vector3(-9,-79,12),Vector3(-111,-28,-18),-19,Vector3(-48,29,-38),2.2,-24]
	],
	# Bổ mạnh. Nâng lưỡi ngoài vai phải, đạp chân tới rồi hãm trước mũi giày.
	[
		[0.25,Vector3(-9,-41,5),Vector3(-132,-9,-19),-28,Vector3(-38,32,-38),1.7,-8],
		[0.36,Vector3(-27,-59,12),Vector3(-160,-6,-22),-32,Vector3(-62,39,-24),1.0,-12],
		[0.40,Vector3(-13,-34,9),Vector3(-155,-4,-19),-29,Vector3(-52,48,-32),1.5,1],
		[0.50,Vector3(32,13,-6),Vector3(-99,10,-6),-4,Vector3(15,54,-42),2.7,25],
		[0.61,Vector3(49,39,-11),Vector3(-74,-3,-6),2,Vector3(35,36,-19),4.0,32],
		[0.75,Vector3(43,42,-9),Vector3(-74,-4,-6),1,Vector3(25,28,-21),3.8,30],
		[0.86,Vector3(20,22,-5),Vector3(-61,-3,-10),-22,Vector3(-8,21,-37),2.0,18]
	]
]
const DURATIONS := [0.66,0.62,1.0]
const COSTS := [12,12,22]
const TITLES := ["Chém ngang","Chém ngược","Bổ mạnh"]
