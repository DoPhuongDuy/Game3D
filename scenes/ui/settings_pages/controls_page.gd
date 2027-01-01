extends RefCounted
## Trang Điều khiển: độ nhạy, đảo chiều, chạy mặc định, đảo chiều cuộn,
## góc nhìn và nút về góc chéo khi đang trong thế giới.


func build(p) -> void:
	p._title("Điều khiển")
	p._slider(0,"Speed","sensitivity",Settings.MIN_SPEED,Settings.MAX_SPEED,25)
	p._cell(1,"Invert",p._toggle.bind("invert_y"))
	p._cell(2,"AutoRun",p._toggle.bind("auto_run"))
	p._cell(3,"ScrollInvert",p._toggle.bind("scroll_invert"))
	p._cell(4,"KeysLink",p._open.bind("keys"))
	p._cell(5,"ViewMode",p._cycle.bind("perspective",[0,1]))
	if not p.page.is_menu: p._cell(6,"Restore",p._restore)


func refresh(p) -> void:
	p._show("Speed","Độ nhạy xoay: %d%%" % Settings.read("sensitivity"))
	p._show("Invert","Đảo chiều dọc: "+p._on_off("invert_y"))
	p._show("AutoRun","Chạy mặc định: "+p._on_off("auto_run"))
	p._show("ScrollInvert","Đảo chiều cuộn: "+p._on_off("scroll_invert"))
	p._show("KeysLink","Phím tắt...")
	p._show("ViewMode","Góc nhìn: "+Settings.VIEW_NAMES[Settings.read("perspective")])
	p._show("Restore","Về góc chéo")


func section() -> String:
	return "controls"
