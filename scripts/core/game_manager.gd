extends Node

enum State { BOOT, MENU, PLAYING, PAUSED }
var state := State.BOOT
var scene_id := ""
var elapsed := 0.0
var _host: Node
var _active: Node
var _busy := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if state == State.PLAYING:
		elapsed += delta

func boot(host: Node) -> bool:
	if state != State.BOOT or not is_instance_valid(host):
		return false
	_host = host
	return switch_scene("scene.menu")

## Chọn dữ liệu thế giới trước khi đưa cảnh vào cây để Valley nạp đúng thư mục.
func switch_scene(id: String, legacy := false) -> bool:
	if _busy or not is_instance_valid(_host) or id == scene_id:
		return false
	if not id.begins_with("scene."):
		return false
	var packed := Registry.asset(id) as PackedScene
	if not packed or not packed.can_instantiate():
		GameLog.error("Không thể mở cảnh " + id)
		return false
	if state == State.BOOT and id != "scene.menu":
		return false
	_busy = true
	var next := packed.instantiate()
	if next == null:
		_busy = false
		GameLog.error("Không thể tạo cảnh " + id)
		return false
	if is_instance_valid(_active):
		_host.remove_child(_active)
		_active.queue_free()
	if id=="scene.preview": next.valley.legacy = legacy
	_active = next
	scene_id = id
	elapsed = 0.0
	_host.add_child(next)
	_set_state(State.MENU if id == "scene.menu" else State.PLAYING)
	GameLog.info("Cảnh " + id)
	EventBus.scene_changed.emit(id)
	_busy = false
	return true

func toggle_pause() -> bool:
	if _busy or state not in [State.PLAYING, State.PAUSED]:
		return false
	_busy = true
	_set_state(State.PAUSED if state == State.PLAYING else State.PLAYING)
	_busy = false
	return true

func _set_state(next: State) -> void:
	var previous := state
	state = next
	get_tree().paused = state == State.PAUSED
	GameLog.info("%s → %s" % [State.keys()[previous], State.keys()[state]])
	EventBus.state_changed.emit(previous, state)
