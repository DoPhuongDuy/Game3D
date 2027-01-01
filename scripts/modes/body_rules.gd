extends RefCounted
## Luật cơ thể của một chế độ: có mất máu, tốn thể lực, hiện thân và thanh
## chỉ số, được đánh và dùng vật không.
var damage := true
var stamina := true
var visible := true
var bars := true
var attacks := true
var uses_objects := true


func _init(takes_damage := true, uses_stamina := true, shows_body := true, shows_bars := true, can_attack := true, can_use := true) -> void:
	damage = takes_damage
	stamina = uses_stamina
	visible = shows_body
	bars = shows_bars
	attacks = can_attack
	uses_objects = can_use
