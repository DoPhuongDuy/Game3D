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
