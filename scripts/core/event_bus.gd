extends Node

signal state_changed(previous: int, current: int)
signal scene_changed(id: String)
signal setting_changed(key: String, value: Variant)
signal logged(level: String, message: String)

# Test runs never overwrite the user's local configuration or application log.
func local_file(filename: String) -> String:
	var prefix := "test_" if "--test" in OS.get_cmdline_user_args() else ""
	return "user://" + prefix + filename
