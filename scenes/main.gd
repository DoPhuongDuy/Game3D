extends Node

var debug_ui := preload("res://scenes/ui/diagnostics.gd").new()

func _ready() -> void:
	add_child(debug_ui)
	if not GameManager.boot($SceneHost):
		GameLog.error("Khởi tạo thất bại.")
		debug_ui.show()
	if "--test" in OS.get_cmdline_user_args():
		var suite = load("res://tests/suite.gd").new()
		add_child(suite)
		suite.run.call_deferred()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	# Bàn đục nhận phím trước kho và menu tạm dừng.
	if $SceneHost.get_child_count() and not debug_ui.visible:
		var page = $SceneHost.get_child(0)
		# Không cho phím kho hay camera chạy xuyên qua trang giao dịch.
		if page.item_page:
			if event.keycode==KEY_ESCAPE or Settings.is_key(event,"atlas") or Settings.is_key(event,"craft") or Settings.is_key(event,"inventory"): page.close_items()
			get_viewport().set_input_as_handled()
			return
		if Settings.is_key(event,"atlas") and GameManager.state==GameManager.State.PLAYING:
			page.open_atlas()
			get_viewport().set_input_as_handled()
			return
		if Settings.is_key(event,"craft") and GameManager.state==GameManager.State.PLAYING:
			page.open_items()
			get_viewport().set_input_as_handled()
			return
		if page.carving_open:
			# Cho phép gõ tên mẫu và điều khiển hộp chọn tệp trong lúc game tạm dừng.
			if get_viewport().gui_get_focus_owner() is LineEdit:
				if event.keycode==KEY_ESCAPE: get_viewport().gui_release_focus()
				return
			page.carving.key(event.keycode)
			get_viewport().set_input_as_handled()
			return
		if Settings.is_key(event,"carve") and GameManager.state==GameManager.State.PLAYING:
			page.open_carving()
			get_viewport().set_input_as_handled()
			return
	# Ưu tiên xoay món đang cầm trước các phím điều khiển nhân vật.
	if not debug_ui.visible and GameManager.state==GameManager.State.PLAYING and $SceneHost.get_child_count():
		var building = $SceneHost.get_child(0).valley.builder
		if building and building.moving and event.keycode==KEY_ESCAPE:
			building.held_changed()
			get_viewport().set_input_as_handled()
			return
		if building and building.kind!="" and Settings.is_key(event,"rotate_piece"):
			building.handle(event)
			get_viewport().set_input_as_handled()
			return
	if Settings.is_key(event,"inventory"):
		if $SceneHost.get_child_count(): $SceneHost.get_child(0).toggle_inventory()
		get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_F3:
			debug_ui.visible = not debug_ui.visible
		KEY_F8:
			if debug_ui.visible:
				GameLog.error("[TEST] Lỗi mẫu từ bảng chẩn đoán")
		KEY_ESCAPE:
			if debug_ui.visible:
				debug_ui.hide()
			elif $SceneHost.get_child_count() and $SceneHost.get_child(0).inventory_open:
				$SceneHost.get_child(0).toggle_inventory()
			elif $SceneHost.get_child_count() and $SceneHost.get_child(0).wardrobe_open:
				$SceneHost.get_child(0).close_wardrobe()
			elif $SceneHost.get_child_count() and $SceneHost.get_child(0).options:
				$SceneHost.get_child(0).close_settings()
			else:
				GameManager.toggle_pause()
		_:
			return
	get_viewport().set_input_as_handled()
