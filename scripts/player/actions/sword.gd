extends RefCounted
## Ba đường kiếm. Góc ghi theo độ, tính từ tư thế nghỉ của xương.
## Mỗi hàng gồm mốc thời gian, eo XYZ, vai kiếm XYZ, cổ tay X, tay khiên X,
## độ chùng gối và bước chân. Trục +Z hướng ra trước nhân vật.
##
## Mỗi đòn có bốn pha: lấy đà sâu (xoắn eo, kéo kiếm ra sau, dồn trọng tâm
## về chân sau), giữ đà một nhịp ngắn, chém vụt qua điểm chạm ở mốc 0,5 và
## vung theo đà thật sâu sang phía bên kia rồi mới thu về. ActionMotion tăng
## tốc đoạn ngay trước điểm chạm và hãm dần đoạn sau, nên lực dồn vào một
## khoảnh khắc thay vì trải đều cả đòn.
const CONTACT := 0.5
const CUTS := [
	[
		[0.30,Vector3(-10,-68,8),Vector3(-98,-82,-24),-58,-24,2.2,-10],
		[0.42,Vector3(-12,-74,9),Vector3(-102,-90,-27),-64,-22,2.5,-12],
		[0.50,Vector3(8,8,-4),Vector3(-88,4,-2),-20,-52,2.7,22],
		[0.60,Vector3(18,72,-10),Vector3(-70,96,12),2,-40,3.0,30],
		[0.74,Vector3(16,76,-10),Vector3(-66,99,14),4,-36,2.8,28]
	],
	[
		[0.28,Vector3(2,64,-10),Vector3(-68,94,14),-8,-30,2.0,18],
		[0.40,Vector3(4,70,-11),Vector3(-72,100,16),-12,-28,2.3,20],
		[0.50,Vector3(8,-6,4),Vector3(-90,-8,-4),-22,-55,2.7,-18],
		[0.60,Vector3(-2,-72,10),Vector3(-106,-94,-18),-42,-48,2.5,-26],
		[0.74,Vector3(-4,-76,11),Vector3(-108,-98,-20),-46,-46,2.3,-24]
	],
	[
		[0.34,Vector3(-22,-22,4),Vector3(-172,-10,-10),-72,-55,0.5,12],
		[0.44,Vector3(-26,-24,5),Vector3(-180,-12,-10),-78,-58,0.4,14],
		[0.50,Vector3(14,6,-3),Vector3(-92,2,-2),-20,-28,2.4,26],
		[0.58,Vector3(32,14,-5),Vector3(-34,6,2),16,-16,3.8,32],
		[0.76,Vector3(30,14,-5),Vector3(-36,6,2),14,-18,3.6,30]
	]
]
const DURATIONS := [0.66,0.62,1.0]
const COSTS := [12,12,22]
const TITLES := ["Chém ngang","Chém ngược","Bổ mạnh"]
