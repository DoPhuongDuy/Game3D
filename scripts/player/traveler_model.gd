extends Node3D
## Cùng một bộ khớp cho màn hình ngoại hình và nhân vật thật. Lưới cao
## 48 ô nhỏ, từ đế giày Y=0 đến đỉnh tóc hoặc mũ Y=48. Chân và tay chia
## hai đoạn ở gối và khuỷu, mọi khớp đi qua khung khớp mềm BendRig.
const Motion = preload("res://scripts/player/locomotion.gd")
const Look = preload("res://scripts/player/appearance.gd")
const Part = preload("res://scripts/player/model/voxel_part.gd")
const Head = preload("res://scripts/player/model/portrait.gd")
const Hat = preload("res://scripts/player/model/headgear.gd")
const Outfit = preload("res://scripts/player/model/outfit.gd")
const Gear = preload("res://scripts/player/equipment.gd")
const Pick = preload("res://scripts/player/model/pickaxe.gd")
const Shield = preload("res://scripts/player/model/shield.gd")
const Blocks = preload("res://scripts/voxel/blocks/danh_muc.gd")
const Rig = preload("res://scripts/animation/bend_rig.gd")
const Gait = preload("res://scripts/animation/biped_gait.gd")
const MODEL_HEIGHT := 48.0
const STEP_TIME := 0.12
## Mặt cắt gối và khuỷu, tính từ gốc hông và gốc vai.
const KNEE := -9
const ELBOW := -6
const REACH_TIME := 0.32
const RECOVER_TIME := 0.24
const MotionTrack = preload("res://scripts/player/actions/action_motion.gd")
var action := MotionTrack.new()
signal contact(hand: String)
var step_time := STEP_TIME
var step_offset := 0.0
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
## Khớp gối và khuỷu, con của hông và vai. Đồ cầm tay gắn vào cẳng tay.
var shins: Array[Node3D] = []
var forearms: Array[Node3D] = []
var rig: Rig
var gait := Gait.new()
var recover := 0.0
var silhouette: ShaderMaterial
var gesture := 0.0
var swing_time: float:
	get: return (1.0-action.progress)*action.duration
var phase := 0.0
var idle_time := 0.0
var upper := Node3D.new()
var profile: Look
var trail := preload("res://scripts/player/actions/blade_trail.gd").new()
var held_meshes := {"main":null,"off":null}
var hand_item: MeshInstance3D
## Khớp cổ tay giữ đồ ở tay chính. hand_item là mesh con, xoay quanh cán.
var grip: Node3D
var off_item: Node3D
## Mã khối đang cầm ở mỗi tay, 0 nếu tay đó cầm đồ hoặc để trống.
var held := {"main":0,"off":0}


func _ready() -> void:
	if not profile: profile = Look.read_profile()
	add_child(trail)
	_build_body()


func _build_body() -> void:
	var look := profile.look
	var gear := profile.gear.worn
	add_child(upper)
	upper.name = "UpperBody"
	var key := str([look.skin,look.hair,look.cut,look.beard,gear.head,gear.ears])
	var head := Part.attach(upper,"face"+key,Head.draw.bind(profile),Vector3.UP*34)
	head.name = "Face"
	var neck: Array = [head]
	if gear.head!="":
		var hat := Part.attach(upper,"hat"+gear.head,Hat.draw.bind(gear.head),Vector3.UP*34)
		hat.name = "Headgear"
		neck.append(hat)
	key = str([look.style,look.cloth,gear.chest,gear.neck])
	# Chia áo ngay trên đai. Ngực mang vai và đầu, đai xoay tương đối theo hông.
	var coat := Part.attach_limb(upper,"coat"+key,Outfit.torso.bind(profile),23)
	coat[0].name = "Torso"
	coat[1].name = "Waist"
	coat[2].name = "Belt"
	# Lõi vải nằm bên trong áo, che khe hở khi ngực gập ra khỏi mặt đai.
	Part.attach(coat[1],"lining",_lining)
	for side in [-1,1]:
		var hip := Node3D.new()
		hip.position = Vector3(side*3.5,18,0)
		add_child(hip)
		legs.append(hip)
		shins.append(Part.attach_limb(hip,"leg"+str(side),Outfit.leg.bind(side),KNEE)[1])
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side*9,30,0)
		upper.add_child(shoulder)
		arms.append(shoulder)
		key = str([side,look.skin,look.cloth,gear.chest,gear.wrist,gear.finger])
		forearms.append(Part.attach_limb(shoulder,"arm"+key,Outfit.arm.bind(profile,side),ELBOW)[1])
	rig = Rig.new()
	rig.add("torso",[upper])
	rig.add("waist",[coat[1]])
	rig.add("head",neck)
	rig.add("arm_r",[arms[0]])
	rig.add("arm_l",[arms[1]])
	rig.add("fore_r",[forearms[0]])
	rig.add("fore_l",[forearms[1]])
	rig.add("leg_r",[legs[0]])
	rig.add("leg_l",[legs[1]])
	rig.add("shin_r",[shins[0]])
	rig.add("shin_l",[shins[1]])
	_mount_tools()
	_mount_offhand()


## Vẽ phần áo trong ở gốc eo để hai nửa áo luôn nối nhau khi vặn người.
static func _lining(part: RefCounted) -> void:
	part.b(-5,-2,-4,10,5,8,Color("4c3933"))


## Tay phải của nhân vật nằm phía trái khi nhìn chính diện. Đồ cầm gắn vào
## khớp cổ tay trên cẳng tay: khớp nghiêng cán theo đòn, còn mesh xoay quanh
## chính cán để lưỡi kiếm hay mũi cuốc luôn chĩa theo hướng đánh. Cầm khối
## thì vẽ một khối nhỏ trong lòng bàn tay như Minecraft.
func _mount_tools() -> void:
	var node := _mount_hand(forearms[0],profile.gear.worn.main,int(held.main),-1)
	if node:
		grip = node
		grip.name = "MainHand"
		hand_item = grip.get_child(0)


## Tay trái là tay phụ, nhận mọi thứ: khiên đeo ở cẳng tay như cũ, còn đồ
## hay khối thì cầm giống tay phải nhưng đối xứng.
func _mount_offhand() -> void:
	var id: String = profile.gear.worn.off
	if id=="shield":
		var shield := Part.attach(forearms[1],"shield",Shield.draw,Vector3(4,-7-ELBOW,2))
		shield.rotation.y = 1.01
		shield.name = "OffHand"
		off_item = shield
		return
	var node := _mount_hand(forearms[1],id,int(held.off),1)
	if node:
		node.name = "OffHand"
		off_item = node


func _mount_hand(forearm: Node3D, id: String, block: int, side: int) -> Node3D:
	# Thu nhỏ thành phẩm về lòng bàn tay, giữ cùng điểm gắn như vũ khí.
	var furniture: ArrayMesh = held_meshes.main if side<0 else held_meshes.off
	if furniture:
		var grip_node := Node3D.new()
		grip_node.position = Vector3(side,-11-ELBOW,1)
		forearm.add_child(grip_node)
		var view := MeshInstance3D.new()
		view.mesh = furniture
		view.scale = Vector3.ONE*6.0
		view.position = Vector3(0,-3,1)-furniture.get_aabb().get_center()*6.0
		grip_node.add_child(view)
		return grip_node
	var draw: Callable
	var key := id
	if id!="":
		var weapon := Gear.weapon(id)
		draw = _chisel if id=="chisel" else (weapon.draw if weapon else Pick.draw)
	elif block>0 and Blocks.known(block):
		draw = _cube.bind(Blocks.find(block).tint)
		key = "held_block%d" % block
	else:
		return null
	var pose := pose_of(id)
	var node := Node3D.new()
	node.position = Vector3(side,-11-ELBOW,1)
	node.rotation = Vector3(pose.x,0,pose.z*-side)
	forearm.add_child(node)
	var mesh := Part.attach(node,key,draw)
	mesh.rotation.y = pose.y
	if silhouette: mesh.material_overlay = silhouette
	return node


## Vẽ cán, đai và lưỡi đục vào Part. _mount_hand gắn vào cẳng tay đang cầm.
static func _chisel(p: Part) -> void:
	p.b(-1,-4,-1,2,8,2,Color("ab622e"))
	p.b(-1,3,-1,2,2,2,Color("ffc258"))
	p.b(-1,5,0,2,5,1,Color("c8e3de"))
	p.b(-1,9,0,2,1,1,Color("ffffff"))

static func _cube(p: Part, tint: Color) -> void:
	p.b(-3,-7,-2,6,6,6,tint)
	p.b(-3,-2,-2,6,1,6,tint.lightened(0.12))


## Tư thế cầm khi không đánh của món đang ở tay chính.
func hold_pose() -> Vector3:
	return pose_of(profile.gear.worn.main)


func pose_of(id: String) -> Vector3:
	var item: Gear.Item = Gear.ITEMS.get(id)
	if item and item.id!="": return item.hold
	return Vector3(-0.35,0,0) if id=="" else Vector3(-1.45,PI/2,-0.15)


## Giữ gốc avatar, bóng và các tín hiệu. Đổi đồ hai tay chỉ thay mesh tay.
func refresh_gear(slot: String) -> void:
	action.cancel()
	if slot=="main":
		if grip: grip.free()
		grip = null
		hand_item = null
		_mount_tools()
		return
	if slot=="off":
		if off_item: off_item.free()
		off_item = null
		_mount_offhand()
		return
	upper.free()
	upper = Node3D.new()
	arms.clear()
	forearms.clear()
	shins.clear()
	grip = null
	hand_item = null
	off_item = null
	for leg in legs: leg.free()
	legs.clear()
	_build_body()
	if silhouette: enable_silhouette()


## Vật cản vẫn nhận tia chọn block. Chỉ phần hình của người bị che mới đổi màu.
func enable_silhouette() -> void:
	silhouette = ShaderMaterial.new()
	silhouette.shader = preload("res://shaders/player/behind_wall.gdshader")
	for part: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
		if part!=trail: part.material_overlay = silhouette
	update_center()


func update_center() -> void:
	if silhouette:
		silhouette.set_shader_parameter("actor_center",global_position + Vector3.UP)


func reach() -> void:
	gesture = REACH_TIME


## Phòng thử dùng đúng đường chuyển động của vũ khí đang cầm.
func strike(number := 0, direction := rotation.y, lift := 0.0) -> void:
	action.begin(profile.gear.worn.main,number,direction,lift)
	gesture = 0.0


func begin_step(rise: float) -> void:
	step_offset = position.y - rise
	step_time = 0.0


## Thao tác tay ghi tư thế đích vào khung khớp với lò xo cứng để giữ đúng
## nhịp chạm. Khi thu tay, lò xo mềm hơn trong chốc lát để trở về dáng đi
## mà không giật. Dáng đi được dựng lại mỗi khung từ tốc độ thật.
func animate(speed: float, delta: float, state: Motion.State) -> void:
	if not rig: return
	if step_time < STEP_TIME:
		step_time = minf(STEP_TIME,step_time + delta)
		var remaining := 1.0 - step_time / STEP_TIME
		position.y = step_offset * remaining * remaining
	update_center()
	gait.update(rotation.y,speed,state,delta)
	phase = gait.phase
	idle_time = gait.time
	gesture = maxf(0.0,gesture-delta)
	var touched := action.advance(delta)
	# Trả đai về tư thế trung tính khi chuyển sang chạy hoặc hủy đòn.
	rig.aim("waist",Vector3.ZERO)
	if swing_time>0:
		# Tăng độ bám của khớp khi phát lực để lưỡi bắt kịp nhịp xét trúng.
		rig.omega = action.joint_speed()
		recover = RECOVER_TIME
		action.pose(self)
	else:
		recover = maxf(0.0,recover-delta)
		rig.omega = lerpf(30.0,12.0,recover/RECOVER_TIME)
		# Trở về tư thế cầm: lưỡi dựng lên phía trước, xoay cán mượt về góc đứng.
		if grip:
			var pose := hold_pose()
			var ease := 1.0-exp(-16.0*delta)
			grip.rotation = grip.rotation.lerp(Vector3(pose.x,0,pose.z),ease)
			hand_item.rotation.y = lerpf(hand_item.rotation.y,pose.y,ease)
		gait.pose(rig,hand_item!=null,off_item!=null)
		# Với tay khi đặt khối hoặc bật đèn, phủ lên trên dáng đi.
		if gesture > 0.0:
			var amount := sin(PI*gesture/REACH_TIME)
			rig.aim("arm_r",rig.target("arm_r").lerp(Vector3(-1.35,0,-0.08),amount))
			rig.nudge("fore_r",Vector3(0.15*amount,0,0))
			rig.nudge("torso",Vector3(0.06*amount,-0.12*amount,0))
	rig.settle(delta)
	# Đọc lưỡi sau khi vai và khuỷu đã xoay xong. Vệt và điểm chạm dùng cùng tư thế.
	var blade := Gear.weapon(action.kind) if swing_time>0 else null
	# Giữ vệt ngang đến khi cổ tay mở hết. Ngừng lấy mẫu trước khi kéo kiếm về.
	var wide := action.kind=="sword" and action.index<2
	var sweep := absf(action.progress-action.contact)<0.20 if wide else absf(action.progress-action.contact+0.01)<0.15
	var slash := blade and blade.trail_length>0 and sweep
	trail.trace(hand_item if slash else null,delta,action.index==2,blade.trail_length if blade else 0.0,wide)
	if touched: contact.emit(action.kind)
