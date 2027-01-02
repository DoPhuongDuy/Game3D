extends RefCounted
## Đồng hồ chạy theo giây. Tách thời điểm chạm khỏi số khung hình của máy.
const Gear = preload("res://scripts/player/equipment.gd")
const Mine = preload("res://scripts/player/actions/mining.gd")
const Sword = preload("res://scripts/player/actions/sword.gd")
const Punch = preload("res://scripts/player/actions/punch.gd")
const REST := [0.0,Vector3.ZERO,Vector3.ZERO,-41.25,0,0.0,0]
const END := [1.0,Vector3.ZERO,Vector3.ZERO,-41.25,0,0.0,0]
const DEG := PI/180.0
var kind := ""
var title := ""
var index := 0
var keys := []
var duration := 0.0
var progress := 1.0
var contact := 0.0
var queued := false
var chain_time := 0.0
var aim := 0.0
var lift := 0.0
## Khoảnh khắc khựng ngay sau điểm chạm: đòn gần như đứng lại vài khung
## hình như vừa va vào vật cứng, rồi mới vung theo đà. Tạo cảm giác có lực.
const HITSTOP := 0.055
const STALL_RATE := 0.12
var stall := 0.0


func begin(hand: String, number: int, direction: float, height := 0.0) -> void:
	kind = hand
	index = number
	aim = direction
	lift = height
	progress = 0.0
	queued = false
	chain_time = 0.0
	stall = 0.0
	var weapon := Gear.weapon(hand)
	if weapon:
		keys = weapon.moves[index]
		duration = weapon.seconds[index]
		title = weapon.names[index]
		contact = weapon.contact
	elif hand=="pick":
		keys = Mine.KEYS
		duration = 0.82
		title = "Đào mỏ"
		contact = 0.64
	else:
		keys = Punch.KEYS
		duration = 0.5
		title = "Đấm"
		contact = 0.56


func cancel() -> void:
	progress = 1.0
	chain_time = 0.0
	queued = false


## Khoảng đệm sau đòn cho phép bấm tiếp dù vừa thu kiếm về.
func advance(dt: float) -> bool:
	if progress>=1.0:
		chain_time = maxf(0.0,chain_time-dt)
		return false
	var old := progress
	var slowed := minf(stall,dt)
	stall -= slowed
	progress = minf(1.0,progress+(dt-slowed+slowed*STALL_RATE)/duration)
	var touched := old<contact and progress>=contact
	if touched:
		stall = HITSTOP
		# Phần khung hình vượt điểm chạm đã thuộc nhịp khựng. Tính ngay phần
		# này để máy 30 FPS không vung quá đích rồi mới dừng kiếm.
		if kind=="sword":
			var elapsed := dt-(contact-old)*duration
			var spent := clampf(elapsed,0.0,stall)
			progress = minf(1.0,contact+(elapsed-spent+spent*STALL_RATE)/duration)
			stall -= spent
	var weapon := Gear.weapon(kind)
	if progress>=1.0 and weapon and index+1<weapon.moves.size(): chain_time=0.32
	return touched


## Trả tốc độ lò xo cho TravelerModel. Vai bám nhanh khi chém, thả lỏng lúc thu kiếm.
func joint_speed() -> float:
	if kind!="sword": return 64.0
	var force := smoothstep(0.29,0.42,progress)*(1.0-smoothstep(0.61,0.77,progress))
	return lerpf(64.0,170.0,force)


## Nội suy giữa hai tư thế liền kề. Giữ vận tốc khi đi qua cung đánh nhanh.
func pose(body: Node3D) -> void:
	var a := REST
	var b := END
	for frame in keys:
		if progress<=frame[0]:
			b = frame
			break
		a = frame
	var t := inverse_lerp(float(a[0]),float(b[0]),progress)
	# Lấy đà và thu tay thì mềm. Đoạn chém tăng tốc dồn vào điểm chạm, đoạn
	# theo đà sau đó hãm dần, nên lực tập trung vào một khoảnh khắc.
	if a==REST or b==END: t=smoothstep(0.0,1.0,t)
	elif float(a[0])<contact and float(b[0])>=contact-0.001: t=t*t
	elif float(a[0])>=contact-0.001: t=1.0-(1.0-t)*(1.0-t)
	else: t=smoothstep(0.0,1.0,t)
	var weight := t if a==REST else (1.0-t if b==END else 1.0)
	var bend: Vector3 = a[1].lerp(b[1],t)
	var arm: Vector3 = a[2].lerp(b[2],t)
	# Hông khởi động trước vai. Giữ góc vai theo thân để bàn tay đi ngoài ngực.
	if kind=="sword" and float(a[0])<contact and float(b[0])==contact:
		bend = a[1].lerp(b[1],sqrt(t))
	# Nối hai đầu đường kiếm với tư thế thủ có khuỷu mở, tránh ép tay vào sườn
	# hoặc cắt qua hông khi nối combo. Hệ số giảm về 0 khi đã lấy đủ đà.
	if kind=="sword":
		arm += Vector3(-30,0,-14)*(1.0-weight)
	# Mục tiêu cao hơn mặt đất cần điểm dừng của tay cao hơn.
	arm.x -= lift*weight*smoothstep(0.40,0.64,progress)
	var knee := lerpf(a[5],b[5],t)
	var step := lerpf(a[6],b[6],t)*DEG
	# Ghi vào khung khớp mềm. Lò xo cứng giữ đúng nhịp chạm, còn lúc bắt
	# đầu và thu tay thì nối mượt với dáng đi thay vì nhảy về tư thế nghỉ.
	var rig = body.rig
	var waist := Vector3.UP*19
	var torso := bend*DEG
	var hip_drop := 18.0*(1.0-cos(step)) + knee
	# Độ chùng gối chia cho đùi và cẳng chân để hông hạ mà bàn chân vẫn bám đất.
	var crouch := acos(clampf(1.0-knee/18.0,-1.0,1.0))
	var offset := Vector3(0,-knee,step*4)
	var pivot_yaw := 0.0
	if kind=="sword":
		var belt := Sword.waist_angle(index,progress,torso)
		rig.aim("waist",belt)
		# Hông dẫn chuyển động, kéo theo hai gốc đùi trong khi hướng đánh vẫn cố định.
		pivot_yaw = (torso.y+belt.y)*0.68
		# Từ hông lên đai là 4 ô nhỏ. Bù độ dời để đường gập đi qua
		# thắt lưng, giữ vạt áo ở hông khi ngực nghiêng mạnh.
		var spine := Basis.from_euler(torso)
		offset += spine*(Basis.from_euler(belt)*Vector3.UP-Vector3.UP)*4.0
		# Nâng vai tương ứng độ cúi để mũi kiếm không bổ xuyên mặt đất.
		arm.x -= maxf(0.0,bend.x-12.0)*0.86
	rig.aim("torso",torso,waist-Basis.from_euler(torso)*waist+offset)
	rig.aim("head",Vector3(-torso.x*0.45,-torso.y*0.55,-torso.z*0.5))
	rig.aim("arm_r",arm*DEG)
	rig.aim("fore_r",Vector3(-0.08*weight,0,0))
	# Chuyển vai và khuỷu trái cho bộ động tác kiếm. Đòn khác giữ tư thế ban đầu.
	if kind=="sword":
		Sword.counter_arm(rig,a,b,progress,body.off_item!=null)
	else:
		rig.aim("arm_l",Vector3(lerpf(a[4],b[4],t)*DEG,0,0.19*weight))
		rig.aim("fore_l",Vector3(-0.35*weight,0,0))
	# Chân trước gánh phần lớn độ chùng như thế lao tới, chân sau gần thẳng.
	for i in 2:
		var side := "r" if i==0 else "l"
		var angle := step if i==0 else -step
		var bent := crouch*(1.0 if angle<0.0 else 0.35)
		var splay := (-0.13 if i==0 else 0.13)*weight
		var joint := Vector2(angle-bent,bent*2.0)
		var shift := 0.0
		if kind=="sword":
			# Đưa gốc chân đi cùng thắt lưng, chỉ dịch mô hình trong phạm vi bước.
			shift = step*4.0
			joint = Sword.plant(angle,hip_drop,shift)
		# Xoay quanh tâm hông thay vì chỉ xoay từng chân tại chỗ.
		var hip := Vector3(-3.5 if i==0 else 3.5,0,0)
		var turn := hip.rotated(Vector3.UP,pivot_yaw)-hip
		rig.aim("leg_"+side,Vector3(joint.x,pivot_yaw*0.65,splay),turn+Vector3(0,-hip_drop,shift))
		rig.aim("shin_"+side,Vector3(joint.y,0,0))
	# Cổ tay nghiêng cán theo khung hình, đồng thời xoay cán để lưỡi hoặc mũi
	# cuốc chĩa đúng hướng đòn: chém ngang giữ lưỡi nằm, bổ và đâm dựng lưỡi.
	if body.grip:
		var hold: Vector3 = body.hold_pose()
		var from := hold.x if a==REST else float(a[3])*DEG
		var to := hold.x if b==END else float(b[3])*DEG
		var sweep := Sword.wrist_sweep(index,progress) if kind=="sword" else 0.0
		body.grip.rotation = Vector3(lerpf(from,to,t),0,hold.z*(1.0-weight)+sweep)
		body.hand_item.rotation.y = lerpf(hold.y,roll(),weight)


## Góc xoay cán của đòn hiện tại. Cuốc luôn bổ dọc nên mũi cuốc chĩa xuống.
func roll() -> float:
	var weapon := Gear.weapon(kind)
	if weapon and index<weapon.rolls.size(): return float(weapon.rolls[index])
	return PI/2 if kind=="pick" or not weapon else 0.0
