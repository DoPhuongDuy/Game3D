extends RefCounted
## Luật di chuyển của một chế độ: được bay, luôn bay, có va chạm với địa
## hình (tắt là đi xuyên tường) và tốc độ bay.
var fly := false
var always_fly := false
var collide := true
var fly_speed := 7.0


func _init(can_fly := false, always := false, collides := true, speed := 7.0) -> void:
	fly = can_fly
	always_fly = always
	collide = collides
	fly_speed = speed
