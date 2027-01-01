extends RefCounted
## Trang Âm thanh: âm lượng chung.


func build(p) -> void:
	p._title("Âm thanh")
	p._slider(0,"Volume","volume",0,100,5)


func refresh(p) -> void:
	p._show("Volume","Âm lượng: %d%%" % Settings.read("volume"))


func section() -> String:
	return "audio"
