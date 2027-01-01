extends RefCounted
## Chỉ số gốc và phần cộng từ đồ mặc. Không lưu các giá trị cộng dồn
## để tránh tính hai lần sau khi người chơi nạp lại hồ sơ.
const Gear = preload("res://scripts/player/equipment.gd")
var max_hp := 100
var max_stamina := 100
var hp := 100
var stamina := 100.0
var armor := 0
var attack := 5
var exhausted := false
var rest := 0.0


func _init(gear: Gear) -> void:
	refresh(gear)
	hp = max_hp
	stamina = max_stamina


## Đổi đồ chỉ tính lại giới hạn. Không hồi máu hoặc thể lực khi đeo đi đeo lại.
func refresh(gear: Gear) -> void:
	max_hp = 100+gear.bonus("hp")
	max_stamina = 100+gear.bonus("stamina")
	hp = mini(hp,max_hp)
	stamina = minf(stamina,max_stamina)
	armor = gear.bonus("armor")
	attack = 5+gear.bonus("attack")


## Khi cạn sức phải hồi đủ 20 điểm mới được chạy tiếp, tránh đổi qua lại
## giữa đi và chạy ở mỗi khung hình. Đi thường và nhảy vẫn luôn khả dụng.
func tick(sprinting: bool, dt: float) -> void:
	if sprinting:
		spend(13.0*dt)
	else:
		rest = maxf(0.0,rest-dt)
		if rest<=0.0: stamina = minf(max_stamina,stamina+21.0*dt)
	if stamina >= 20.0: exhausted = false


func spend(cost: float) -> void:
	stamina = maxf(0.0,stamina-cost)
	rest = 0.6
	if stamina <= 0.0: exhausted = true


## Tính va đập khi rơi sâu hơn bốn block, bỏ qua mặt nước và bậc thấp.
func land(speed: float) -> void:
	if speed > 13.5:
		hp = maxi(0,hp-maxi(1,roundi((speed-13.5)*9.0)-armor/2))
