# Hợp đồng Game Core

Godot 4.5.1, GDScript. Một Main sống suốt phiên. Mỗi lần chuyển cảnh, GameManager nạp PackedScene từ Registry, kiểm tra kiểu, tạo nút mới rồi mới tháo cảnh cũ khỏi host. Lỗi tra cứu giữ nguyên trạng thái và cảnh đang chạy. UI và autoload tiếp tục nhận phím khi SceneTree tạm dừng. Nhánh mô phỏng được đặt PROCESS_MODE_PAUSABLE.

## Thứ tự autoload và API
1. EventBus phát state_changed(previous, current), scene_changed(id), setting_changed(key, value), logged(level, message). Bên nghe tự hủy kết nối khi bị giải phóng. Một sự kiện mô tả việc đã xong, không trao quyền sửa dữ liệu gốc.
2. GameLog ghi info, warn, error ra user://game.log, giữ một bản cũ khi vượt ngưỡng và tối đa 80 dòng RAM. Nếu không ghi được, xem F3 và stderr. Lỗi engine có log riêng của Godot.
3. Settings kiểm tra và lưu giới hạn FPS, bóng đổ, bán kính nạp cột, độ nhạy xoay và đảo chiều dọc. Cấu hình hỏng dùng mặc định. Dữ liệu thế giới lưu riêng.
4. Registry nạp data/catalog.json. Khóa dạng loại.tên, chữ thường ASCII, số và gạch dưới. get_record trả bản sao. asset trả tài nguyên dùng chung, bên gọi phải duplicate trước khi sửa. Catalog sai phiên bản, trùng ID hoặc tham chiếu lỗi bị từ chối toàn bộ.
5. GameManager quản lý BOOT → MENU → PLAYING ⇄ PAUSED. PLAYING hoặc PAUSED có thể về MENU. Đồng hồ phiên tính bằng giây mô phỏng, đặt lại khi vào cảnh thử. Main chịu trách nhiệm hiển thị.

## Đường biên dữ liệu
Định nghĩa tĩnh gồm id, fields, path tùy chọn và refs. Thực thể có instance_id riêng, definition_id tham chiếu catalog, version và state tuần tự hóa được. Không lưu Node, Callable hay tên hiển thị làm khóa. Mỗi hệ thống sở hữu trạng thái của nó. Ví dụ Building phát house_completed với mã nhà, NPC kiểm tra rồi nhận nhà, Save ghi hai trạng thái theo mã. Bản 0.2 lưu các block đã sửa theo từng chunk. Xem [luồng xử lý và lưu block](GIAI-DOAN-2.md). Cấu trúc dữ liệu của các giai đoạn sau vẫn là dự thảo.

| Hệ thống dự kiến | Khóa và trạng thái tối thiểu | Tín hiệu đề xuất |
|---|---|---|
| World, voxel, chisel | world_id, seed, chunk_xyz, edits, resolution | chunk_changed |
| Player, progression | actor_id, position, stats, xp, skills | level_changed |
| Item, crafting | owner_id, slots, item_id, quantity, durability | inventory_changed |
| Building | house_id, bounds, objects, occupants | house_completed |
| NPC, quan hệ | actor_id, home_id, schedule_id, trust | home_assigned |
| Combat, enemy | actor_id, hp, ai_state, loot_claimed | enemy_defeated |
| Dungeon | run_id, room_ids, cleared, doors | room_cleared |
| Dialogue, quest, story | quest_id, step, flags, rewards | quest_advanced |
| Phe phái, kinh tế | faction_id, reputation, prices, day | day_changed |
| Save | schema_version, world_id, entity_records | world_loaded |

Chỉ thêm GDExtension khi đo được nút thắt. Không gọi mã xây mesh từ NPC hay từ UI.
