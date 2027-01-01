extends Node

const SOURCE := "res://data/catalog.json"
var _records := {}
var _id_pattern := RegEx.create_from_string("^[a-z][a-z0-9_]*[.][a-z][a-z0-9_]*$")

func _ready() -> void:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(SOURCE)) != OK:
		GameLog.error("Catalog JSON lỗi tại dòng %d" % parser.get_error_line())
	elif not replace_catalog(parser.data):
		GameLog.error("Catalog không hợp lệ.")
	else:
		GameLog.info("Đã nạp %d định nghĩa." % count())

func count() -> int:
	return _records.size()

func replace_catalog(doc: Variant) -> bool:
	if not doc is Dictionary or doc.get("version") != 1 or not doc.get("records") is Array:
		return false
	var candidate := {}
	for row in doc.records:
		if not row is Dictionary or not row.get("id") is String:
			return false
		var id: String = row.id
		if not _id_pattern.search(id) or candidate.has(id):
			return false
		if not row.get("fields", {}) is Dictionary or not row.get("refs", []) is Array:
			return false
		if row.has("path") or id.begins_with("scene."):
			var path: Variant = row.get("path")
			if not path is String or not path.begins_with("res://") or ".." in path:
				return false
			if not ResourceLoader.exists(path):
				return false
			if id.begins_with("scene.") and not path.ends_with(".tscn"):
				return false
		candidate[id] = row.duplicate(true)
	for row in candidate.values():
		for ref in row.get("refs", []):
			if not ref is String or not candidate.has(ref):
				return false
	if not candidate.has("scene.menu") or not candidate.has("scene.preview"):
		return false
	_records = candidate
	return true

func get_record(id: String) -> Dictionary:
	return _records.get(id, {}).duplicate(true)

func asset(id: String) -> Resource:
	var path: String = _records.get(id, {}).get("path", "")
	if path.is_empty():
		return null
	return ResourceLoader.load(path)

func new_instance(id: String, instance_id: String) -> Dictionary:
	if not _records.has(id) or instance_id.strip_edges().is_empty():
		return {}
	return {"version": 1, "definition_id": id, "instance_id": instance_id, "state": {}}
