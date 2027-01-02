extends Node3D
## Ghép các module của Bến Thông. Game Core quản lý vòng đời của toàn bộ cảnh.
const World = preload("res://scripts/world/the_gioi_lon.gd")
const Renderer = preload("res://scripts/world/hien_thi_chunk.gd")
const Frame = preload("res://scripts/world/khung_vung.gd")
const Player = preload("res://scripts/player/player.gd")
const Interaction = preload("res://scripts/player/player_interaction.gd")
const Lamp = preload("res://scripts/interaction/bridge_lamp.gd")
const LandingShadow = preload("res://scripts/rendering/landing_shadow.gd")
const CameraRig = preload("res://scripts/rendering/iso_camera.gd")
const Tool = preload("res://scripts/voxel/block_tool.gd")
const Modes = preload("res://scripts/modes/modes.gd")
signal notice(text: String)
var map: World
var view := Renderer.new()
var frame := Frame.new()
var camera := CameraRig.new()
var player: Player
var interaction: Interaction
var lamps: Array[Lamp] = []
var landing: LandingShadow
var tool: Tool
const Builder = preload("res://scripts/building/builder.gd")
var builder: Builder
var ground: Node3D
var practice: Node3D
var sun := DirectionalLight3D.new()
var water := MeshInstance3D.new()
var waves := ShaderMaterial.new()
var is_menu := false
var legacy := false
var env: Environment


## Đọc seed từ Registry giai đoạn 1. Menu minh họa luôn dùng dữ liệu tạm,
## chỉ cảnh đang chơi mới đọc ghi thư mục riêng của phiên bản địa hình.
func _ready() -> void:
	var fields: Dictionary = Registry.get_record("location.pine").fields
	var folder := "user://worlds/pine_v%d_%d" % [int(fields.terrain_version),int(fields.seed)]
	# Tách địa hình mới khỏi thung lũng và nền phẳng cũ. Mỗi thế giới có kho riêng.
	var atlas: World.Terrain.Atlas
	if not is_menu and not legacy:
		atlas = World.Terrain.Atlas.new(int(fields.seed))
		folder = "user://worlds/continents_v3_%d" % int(fields.seed)
	if is_menu or "--test" in OS.get_cmdline_user_args(): folder = ""
	map = World.new(int(fields.seed),folder,atlas)
	map.ignore_locks = Modes.current().ignores_locks()
	map.storage_issue.connect(_report)
	_lighting()
	# Khởi tạo mặt nước và lưới trước vì lần nạp đầu phát window_changed ngay.
	add_child(frame)
	waves.shader = preload("res://shaders/water/river.gdshader")
	water.material_override = waves
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	add_child(view)
	view.window_changed.connect(_window_changed)
	# Cảnh minh họa trên menu giữ nguyên bố cục nhỏ, không nạp thế giới lớn.
	if not is_menu: view.requested_radius = Settings.read("radius")
	view.setup(map)
	camera.menu = is_menu
	add_child(camera)
	if not is_menu:
		player = Player.new()
		player.world_width = map.width
		var start := map.spawn_xz
		player.position = Vector3(start.x+0.5,map.surface(start.x,start.y)+0.02,start.y+0.5)
		add_child(player)
		player.avatar.enable_silhouette()
		landing = LandingShadow.new()
		add_child(landing)
		tool = Tool.new()
		add_child(tool)
		tool.setup(map,player,camera)
		tool.feedback.connect(notice.emit)
		# Ghép Builder sau khi BlockTool đã nạp kho. HUD truy cập qua valley.builder.
		builder = Builder.new()
		add_child(builder)
		builder.setup(tool,view)
		tool.builder = builder
		# Ghép bộ hiển thị đồ rơi với cùng kho đã nạp cho Builder.
		ground = preload("res://scripts/inventory/ground_items.gd").new()
		add_child(ground)
		ground.setup(tool)
		practice=preload("res://scripts/combat/practice.gd").new()
		add_child(practice)
		_setup_interactions()
		EventBus.state_changed.connect(_state_changed)
	_update_view(0.0)


## Hai trụ gỗ đã có từ giai đoạn 2. Mỗi trụ có công tắc riêng. Việc
## đặt hoặc đào khối vẫn qua BlockTool để cùng đi theo cơ chế lưu cũ.
func _setup_interactions() -> void:
	interaction = Interaction.new()
	add_child(interaction)
	interaction.setup(player,camera)
	tool.interaction = interaction
	if map.terrain.atlas: return
	var center := World.Terrain.CENTER
	for offset in [-5,4]:
		var cell := Vector3i(center+offset,8,center-1)
		var lamp := Lamp.new(cell,"bờ tây" if offset < 0 else "bờ đông")
		add_child(lamp)
		lamps.append(lamp)
		interaction.targets.append(lamp)
		if offset > 0: lamp.use()
	map.changed.connect(_sync_lamps)
	_sync_lamps()


func _sync_lamps(_cell := Vector3i.ZERO) -> void:
	for lamp in lamps:
		lamp.sync(map)


## Ánh sáng và bóng đổ dùng thiết lập đã lưu ở giai đoạn 1.
func _lighting() -> void:
	env = Environment.new()
	env.adjustment_enabled = true
	env.adjustment_brightness = Settings.read("brightness") / 100.0
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("fbf8ef")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e3efff")
	env.ambient_light_energy = 0.67
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var sky := WorldEnvironment.new()
	sky.environment = env
	add_child(sky)
	sun.light_color = Color("fff0cc")
	sun.light_energy = 1.12
	sun.rotation_degrees = Vector3(-55,-38,0)
	sun.shadow_enabled = Settings.read("shadows")
	sun.directional_shadow_max_distance = 210.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	EventBus.setting_changed.connect(_setting_changed)


func _setting_changed(key: String,value: Variant) -> void:
	if key == "shadows": sun.shadow_enabled = value
	if key == "brightness": env.adjustment_brightness = value / 100.0
	if key == "game_mode": map.ignore_locks = Modes.at(value).ignores_locks()
	# Trong lúc tạm dừng chỉ nhớ lựa chọn cuối. Khi tiếp tục, focus sẽ
	# tự tính phần cần nạp hoặc dỡ dù người chơi vẫn đứng cùng một cột.
	if key == "radius" and not is_menu: view.requested_radius = value


## Nước chỉ phủ phần bản đồ hợp lệ. Không tạo collider vì có thể bơi qua.
func _window_changed() -> void:
	var end := map.width/World.CHUNK
	var reach := Vector2i.ONE * view.radius
	var lo := (view.center-reach).max(Vector2i.ZERO)*World.CHUNK
	var hi := (view.center+reach+Vector2i.ONE).min(Vector2i.ONE*end)*World.CHUNK
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(hi-lo)
	water.mesh = mesh
	water.position = Vector3((lo.x+hi.x)*0.5,World.SEA-0.25,(lo.y+hi.y)*0.5)
	frame.redraw(view.center,end,view.radius)
	_sync_lamps()
	if not is_menu:
		camera.set_radius(view.radius)
		sun.directional_shadow_max_distance = 210.0 + 49.0 * (view.radius - 1)


## Không giữ cú nhấp chưa xử lý hay yêu cầu nhảy qua menu tạm dừng.
func _state_changed(_previous: int, current: int) -> void:
	if current == GameManager.State.PAUSED:
		camera.cancel_drag()
		interaction.cancel()
		tool.cancel()
		player.clear_input()


func _report(text: String) -> void:
	GameLog.error(text)
	notice.emit(text)


## Nạp lại vùng xuất phát trước khi tìm mặt trên vì người chơi có thể đã đi rất xa.
func respawn_point() -> Vector3:
	var start := map.spawn_xz
	view.focus(start / World.CHUNK)
	notice.emit("Bạn đã trở lại Bến Thông")
	return Vector3(start.x+0.5,map.surface(start.x,start.y)+0.02,start.y+0.5)


func _process(delta: float) -> void:
	_update_view(delta)


## Cập nhật tia đo sàn trong nhịp vật lý, sau khi nhân vật đã di chuyển.
func _physics_process(_delta: float) -> void:
	if player:
		landing.track(player.global_position,World.SEA-0.25)


## Cập nhật hàng đợi theo chân người. Chỉ đổi vị trí lưới sau khi ghép xong.
func _update_view(delta: float) -> void:
	var feet := Vector3.ZERO
	if player:
		# Tâm camera đi theo hình đang bước lên bậc. Chunk vẫn theo chân vật lý.
		feet = player.position + Vector3.UP * player.avatar.position.y
		view.focus(Vector2i(floori(feet.x),floori(feet.z)) / World.CHUNK)
	camera.track(view.center,feet,delta)
	if player:
		player.yaw = camera.yaw
		# Góc nhìn thứ nhất ẩn thân mình, thân vẫn quay theo hướng nhìn.
		player.first_person = camera.first_person
		player.avatar.visible = not camera.first_person and Modes.current().shows_body()
	frame.visible = camera.wide and not is_menu
	view.ground.set_shader_parameter("show_grid",camera.wide)
	waves.set_shader_parameter("show_grid",camera.wide)
	waves.set_shader_parameter("seconds",GameManager.elapsed)
