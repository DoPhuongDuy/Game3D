extends CanvasLayer

var label := Label.new()

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var panel := Panel.new()
	panel.position = Vector2(34,30)
	panel.size = Vector2(690,428)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("10292ef5")
	style.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel",style)
	add_child(panel)
	label.position = Vector2(24,18)
	label.size = Vector2(646,400)
	label.clip_text = true
	label.add_theme_font_size_override("font_size",18)
	label.add_theme_color_override("font_color",Color("e8ffe6"))
	panel.add_child(label)

func _process(_delta: float) -> void:
	if not visible:
		return
	var lines := [
		"GAME CORE     /     F3 đóng     •     F8 ghi lỗi thử",
		"%s    •    %s    •    %.2f s" % [GameManager.State.keys()[GameManager.state], GameManager.scene_id,GameManager.elapsed],
		"%d FPS    /    Giới hạn %d    •    %d định nghĩa    •    %d lỗi" % [Engine.get_frames_per_second(),Engine.max_fps,Registry.count(),GameLog.errors],
		ProjectSettings.globalize_path(GameLog.path) if GameLog.disk_ok else "Không ghi được log xuống đĩa",
		""
	]
	# Lấy số liệu của đúng cảnh đang mở, kể cả khi tạm dừng.
	var host := get_parent().get_node("SceneHost")
	if host.get_child_count():
		var view = host.get_child(0).valley.view
		lines.insert(3,"%d chunk RAM   •   %d khối đặc   •   %d mặt ghép" % [
			view.map.loaded.size(),view.block_count,view.quad_count])
	for entry in GameLog.lines.slice(-8):
		lines.append(entry)
	label.text = "\n".join(lines)
