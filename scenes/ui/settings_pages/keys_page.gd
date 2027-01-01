extends RefCounted
## Trang Phím tắt: mỗi thao tác một nút, bấm rồi nhấn phím mới. Esc để trống,
## bấm chuột để hủy. Việc bắt phím do panel lo.


func build(p) -> void:
	p._title("Phím tắt")
	var actions := Settings.KEY_DEFAULTS.keys()
	for i in actions.size():
		var action: String = actions[i]
		var at := Vector2(p.LEFT_X if i<8 else p.RIGHT_X,124+(i%8)*p.ROW)
		p._button("Key_"+action,int(at.x),int(at.y),p.HALF,p._listen.bind(action))


func refresh(p) -> void:
	for action: String in Settings.KEY_DEFAULTS:
		var shown: String = "> Nhấn phím <" if p.waiting==action else Settings.key_name(Settings.key(action))
		p._show("Key_"+action,"%s: %s" % [Settings.KEY_NAMES[action],shown])


func section() -> String:
	return "keys"
