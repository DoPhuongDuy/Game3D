extends RefCounted
## Trang chính của Cài đặt: một cột dẫn tới các trang con, nút Xong bên dưới.
## Mỗi trang là một thành phần ghép vào SettingsPanel, chỉ dựng nút của
## mình và viết lại chữ từ Settings. Khung chung và cách lưu nằm ở panel.
const LINKS := [["Graphics","Đồ họa...","video"],["Controls","Điều khiển...","controls"],["Keys","Phím tắt...","keys"],["Audio","Âm thanh...","audio"]]


func build(p) -> void:
	p._title("Cài đặt")
	for i in LINKS.size():
		p._button(LINKS[i][0],440,p.TOP+i*p.ROW,400,p._open.bind(LINKS[i][2]))
	p._button("Back",440,p.TOP+LINKS.size()*p.ROW+16,400,p.page.close_settings,true).grab_focus()


func refresh(p) -> void:
	for link in LINKS: p._show(link[0],link[1])
	p._show("Back","Xong")


## Trang chính không có nút Mặc định.
func section() -> String:
	return ""
