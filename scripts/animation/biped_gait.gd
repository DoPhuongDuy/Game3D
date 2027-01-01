extends RefCounted
## Dáng di chuyển thủ tục cho sinh vật hai chân. Đùi, cẳng chân, cánh tay
## và cẳng tay gập riêng; thân nghiêng theo tốc độ, xoắn ngược nhịp chân,
## nghiêng vào vòng cua; đầu giữ hướng nhìn ổn định; chạm đất thì nhún gối.
## Mọi tham số đều được làm mượt trước khi dựng tư thế, nên chuyển giữa
## đứng, đi, chạy, nhảy, rơi và bơi không có điểm gãy.
##
## Tên khớp: torso, head, arm_r, fore_r, arm_l, fore_l, leg_r, shin_r,
## leg_l, shin_l. Trục +Z hướng ra trước. Xoay X dương đưa chân ra sau,
## xoay X âm đưa tay ra trước. Mob chỉ cần khai báo đúng tên khớp.
const Motion = preload("res://scripts/player/locomotion.gd")
## Chiều dài cả chân và độ cao khớp hông so với gốc, theo đơn vị lưới.
var leg_length := 18.0
var waist := Vector3.UP*19
var phase := 0.0
var time := 0.0
var pace := 0.0
var run := 0.0
var air := 0.0
var rising := 0.0
var swim := 0.0
var land := 0.0
var lean := 0.0
var idle := 1.0
var air_time := 0.0
var _last_yaw := NAN


## Gọi mỗi khung với tốc độ ngang thật sau va chạm và trạng thái di chuyển.
func update(yaw: float, speed: float, state: int, delta: float) -> void:
	time += delta
	var in_air := state == Motion.State.RISE or state == Motion.State.FALL
	var swimming := state == Motion.State.SWIM
	if in_air:
		air_time += delta
	else:
		if air_time > 0.2 and not swimming:
			land = maxf(land,clampf(air_time*1.5,0.35,1.0))
		air_time = 0.0
	land *= exp(-5.0*delta)
	var turn := 0.0
	if not is_nan(_last_yaw) and delta > 0.0:
		turn = wrapf(yaw-_last_yaw,-PI,PI)/delta
	_last_yaw = yaw
	var grounded := not in_air and not swimming
	phase += delta*(5.0 if swimming else speed*2.7)
	pace = _follow(pace,minf(0.9,speed*0.135) if grounded else 0.0,10.0,delta)
	run = _follow(run,clampf((speed-3.4)/3.0,0.0,1.0) if grounded else run,6.0,delta)
	air = _follow(air,1.0 if in_air else 0.0,16.0,delta)
	rising = _follow(rising,1.0 if state == Motion.State.RISE else 0.0,9.0,delta)
	swim = _follow(swim,1.0 if swimming else 0.0,6.0,delta)
	lean = _follow(lean,clampf(-turn*0.045*minf(1.0,speed/3.0),-0.32,0.32),8.0,delta)
	idle = _follow(idle,1.0 if grounded and speed < 0.08 else 0.0,5.0,delta)


## Dựng tư thế đích vào khung khớp. holding: tay phải cầm đồ,
## guarding: tay trái mang khiên.
func pose(rig, holding := false, guarding := false) -> void:
	var s := sin(phase)
	var c := cos(phase)
	var a := pace
	var moving := clampf(a*2.5,0.0,1.0)
	# Chân: đùi lắc theo sin, gối gập khi chân vung lên phía trước.
	var knee := 0.9*a + 0.8*run
	var hip := [s*a, -s*a]
	var shin := [maxf(0.0,-c)*knee + 0.08*a, maxf(0.0,c)*knee + 0.08*a]
	# Hạ hông đúng bằng phần chân ngắn lại để bàn chân trụ không lún hay hẫng.
	var drop := leg_length*(1.0-cos(absf(s)*a))*0.85 + 1.1*run
	# Thân: nghiêng trước khi tăng tốc, xoắn vai ngược nhịp chân.
	var pitch := 0.05*moving + 0.2*run
	var twist := s*a*0.3
	var roll := lean
	var breath := sin(time*2.6)*idle
	var rise := (breath-1.0)*0.13
	# Tay: vung ngược chân, khuỷu gập nhiều hơn khi chạy.
	var swing := 0.85 + 0.3*run
	var arm := [-s*a*swing, s*a*swing]
	var elbow := [-(0.16 + 0.95*run + 0.25*a) - maxf(0.0,s)*a*0.35*run,
		-(0.16 + 0.95*run + 0.25*a) - maxf(0.0,-s)*a*0.35*run]
	var spread := 0.06 + 0.1*run
	var arm_z := [-spread, spread]
	# Lớp đứng yên: thở, tay đung đưa nhẹ, đầu thỉnh thoảng nhìn quanh.
	arm[0] += sin(time*1.7)*0.035*idle
	arm[1] += sin(time*1.7+1.3)*0.035*idle
	arm_z[0] -= (0.02+0.02*breath)*idle
	arm_z[1] += (0.02+0.02*breath)*idle
	var look_yaw := (sin(time*0.41)*0.26 + sin(time*1.13)*0.05)*idle
	var look_pitch := sin(time*0.29)*0.05*idle
	if holding:
		arm[0] = arm[0]*0.6 - 0.2*(1.0-run*0.5)
		elbow[0] -= 0.3
	if guarding:
		arm[1] = arm[1]*0.6 - 0.12
		elbow[1] -= 0.4
	# Trên không: nhảy thì co gối giơ tay, rơi thì dang tay giữ thăng bằng.
	var flail := sin(time*9.0)*0.1
	var air_hip := [lerpf(-0.25,-0.7,rising), lerpf(0.2,0.38,rising)]
	var air_shin := [lerpf(0.55,1.3,rising), lerpf(0.35,0.55,rising)]
	var air_arm := [lerpf(-0.6+flail,-1.18,rising), lerpf(-0.6-flail,-1.5,rising)]
	var air_elbow := [lerpf(-0.3,-0.5,rising), lerpf(-0.3,-0.5,rising)]
	var air_z := [lerpf(-0.6,-0.12,rising), lerpf(0.6,0.12,rising)]
	for i in 2:
		hip[i] = lerpf(hip[i],air_hip[i],air)
		shin[i] = lerpf(shin[i],air_shin[i],air)
		arm[i] = lerpf(arm[i],air_arm[i],air)
		elbow[i] = lerpf(elbow[i],air_elbow[i],air)
		arm_z[i] = lerpf(arm_z[i],air_z[i],air)
	pitch = lerpf(pitch,lerpf(-0.05,0.12,rising),air)
	drop *= 1.0-air
	# Dưới nước: đạp chân xen kẽ, sải tay rộng, thân đổ về trước.
	if swim > 0.001:
		var stroke := sin(phase)
		for i in 2:
			var side := 1.0 if i == 0 else -1.0
			hip[i] = lerpf(hip[i],0.32*stroke*side,swim)
			shin[i] = lerpf(shin[i],0.4+0.3*stroke*side,swim)
			arm[i] = lerpf(arm[i],-1.3+0.65*stroke*side,swim)
			elbow[i] = lerpf(elbow[i],-0.3,swim)
		pitch = lerpf(pitch,0.35,swim)
	# Nhún khi tiếp đất: gập gối, hạ hông, thân và tay đổ về trước.
	if land > 0.001:
		var crouch := 0.55*land
		for i in 2:
			hip[i] -= crouch
			shin[i] += crouch*2.0
			arm[i] -= 0.35*land
			elbow[i] -= 0.3*land
		drop += leg_length*(1.0-cos(crouch))
		pitch += 0.32*land
	# Đầu bù lại độ xoắn và nghiêng của thân để mắt nhìn ổn định.
	var head := Vector3(look_pitch - pitch*0.6 + 0.15*land, look_yaw - twist*0.8, -roll*0.5)
	var torso := Vector3(pitch,twist,roll)
	rig.aim("torso",torso,pivot(torso) + Vector3(0,rise-drop,0))
	rig.aim("head",head)
	rig.aim("leg_r",Vector3(hip[0],0,-0.03),Vector3(0,-drop,0))
	rig.aim("leg_l",Vector3(hip[1],0,0.03),Vector3(0,-drop,0))
	rig.aim("shin_r",Vector3(shin[0],0,0))
	rig.aim("shin_l",Vector3(shin[1],0,0))
	rig.aim("arm_r",Vector3(arm[0],0,arm_z[0]))
	rig.aim("arm_l",Vector3(arm[1],0,arm_z[1]))
	rig.aim("fore_r",Vector3(elbow[0],0,0))
	rig.aim("fore_l",Vector3(elbow[1],0,0))


## Độ dời để thân xoay quanh eo thay vì quanh gót chân.
func pivot(rotation: Vector3) -> Vector3:
	return waist - Basis.from_euler(rotation)*waist


static func _follow(value: float, goal: float, rate: float, delta: float) -> float:
	return lerpf(value,goal,1.0-exp(-rate*delta))
