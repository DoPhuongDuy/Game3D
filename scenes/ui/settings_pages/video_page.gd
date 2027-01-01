extends RefCounted
## Trang Đồ họa: tầm nhìn, FPS, VSync, toàn màn hình, bóng, khử răng cưa,
## độ phân giải 3D, độ sáng, hạt vỡ khối và FOV góc nhìn thứ nhất.


func build(p) -> void:
	p._title("Đồ họa")
	p._slider(0,"Radius","radius",Settings.MIN_RADIUS,Settings.MAX_RADIUS,1)
	p._cell(1,"FPS",p._cycle.bind("fps",Settings.LIMITS))
	p._cell(2,"VSync",p._toggle.bind("vsync"))
	p._cell(3,"Fullscreen",p._toggle.bind("fullscreen"))
	p._cell(4,"Shadow",p._toggle.bind("shadows"))
	p._cell(5,"MSAA",p._cycle.bind("msaa",Settings.MSAA))
	p._slider(6,"Scale3D","scale3d",50,100,10)
	p._slider(7,"Brightness","brightness",50,150,5)
	p._cell(8,"Particles",p._toggle.bind("particles"))
	p._slider(9,"FOV","fov",50,110,5)


func refresh(p) -> void:
	var side := 2*int(Settings.read("radius"))+1
	p._show("Radius","Tầm nhìn: %d × %d vùng" % [side,side])
	var fps: int = Settings.read("fps")
	p._show("FPS","Giới hạn FPS: "+("Không giới hạn" if fps==0 else str(fps)))
	p._show("VSync","VSync: "+p._on_off("vsync"))
	p._show("Fullscreen","Toàn màn hình: "+p._on_off("fullscreen"))
	p._show("Shadow","Bóng đổ: "+p._on_off("shadows"))
	p._show("MSAA","Khử răng cưa: "+Settings.MSAA_NAMES[Settings.MSAA.find(Settings.read("msaa"))])
	p._show("Scale3D","Độ phân giải 3D: %d%%" % Settings.read("scale3d"))
	p._show("Brightness","Độ sáng: %d%%" % Settings.read("brightness"))
	p._show("Particles","Hạt vỡ khối: "+p._on_off("particles"))
	p._show("FOV","FOV góc thứ nhất: %d°" % Settings.read("fov"))


func section() -> String:
	return "video"
