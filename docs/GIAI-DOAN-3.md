# Bến Thông 0.3.3 · Nhân vật và camera

## Chọn nhân vật ở màn hình chính

Chọn **Ngoại hình**. Dùng hai mũi tên để nạp một bộ mẫu hoàn chỉnh. Vệ binh mặc giáp thép, cầm kiếm bạc và khiên. Du lâm mặc giáp da, đeo dây chuyền, hoa tai và vòng tay. Lữ khách đội mũ nắng và mang cuốc chim. Tất cả các mẫu đều dùng chung chuyển động và chiều cao đứng 2 block.

- Kéo ngang mô hình để xem mặt sau, lăn chuột để phóng to, chọn **Thử động tác** để xem vung tay. Thẻ **Ngoại hình** cho chọn tóc, râu và màu. Có thể cần tháo mũ mới thấy hết tóc.
- Thẻ **Trang bị** có 8 ô. Bấm nhiều lần vào mỗi ô để đổi món hoặc tháo ra. Các chỉ số bên dưới phản ánh bộ đồ đang thử. Đổi sang mẫu mới sẽ thay toàn bộ bản nháp bằng bộ mặc định của mẫu đó.
- Chọn **Lưu nhân vật** rồi **Vào thế giới**. Bấm **Quay lại** hoặc Esc sẽ hủy thay đổi chưa lưu. Một hồ sơ trên máy được lưu ở `%APPDATA%\Game3D\Preview\appearance.cfg`. Tệp này tách khỏi dữ liệu địa hình.
- Trong game, nhấn **I** mở kho, **V** đổi tay, **X** đánh thường, **C** bổ kiếm. Chuột trái đánh hoặc phá, giữ để làm liên tục. Cuốc phá một nhát, tay không cần 3 cú, và chỉ loại đã bật `breakable` mới vỡ. Bản phát hành khóa tất cả. Chuột phải dùng vật đang trỏ như đèn cầu, nếu không thì đặt block từ kho. Xem [hướng dẫn kho đồ và vũ khí](KHO-DO-VA-VU-KHI.md). Chỉ số công đã có trên hồ sơ, việc gây sát thương cho quái thuộc giai đoạn chiến đấu.
- Chạy tiêu hao thể lực và tự chuyển sang đi khi cạn. Thể lực hồi khi nghỉ hoặc đi thường. Rơi từ trên cao xuống đất có thể mất máu, giáp giảm lượng mất. Hết máu sẽ trở lại khu vực cầu. Máu và thể lực được nạp đầy khi vào thế giới.

## Tùy chỉnh và thêm đồ

| Thành phần | Tệp cần mở | Cách chỉnh |
|---|---|---|
| Hồ sơ, ba mẫu gợi ý và bảng màu | [appearance.gd](../scripts/player/appearance.gd) | `preset`, `read_profile`, `save` |
| Ô đồ và chỉ số cộng thêm | [equipment.gd](../scripts/player/equipment.gd) | `SLOTS`, `ITEMS`, `equip`, `bonus` |
| Máu, thể lực, giáp, công | [character_stats.gd](../scripts/player/character_stats.gd) | `_init`, `tick`, `spend`, `land` |
| Menu, bệ và góc xoay khi thử | [wardrobe.gd](../scenes/ui/wardrobe.gd), [portrait_stage.gd](../scenes/ui/portrait_stage.gd) | `_refresh`, `_equipment`, `show_profile` |
| Mặt, tóc, râu, tai, mũ | [portrait.gd](../scripts/player/model/portrait.gd), [headgear.gd](../scripts/player/model/headgear.gd) | Tọa độ tính từ cổ, đỉnh đầu ở ô 14 |
| Giáp, khăn, ủng, dây chuyền, vòng và nhẫn | [outfit.gd](../scripts/player/model/outfit.gd) | `torso`, `arm`, `leg` |
| Công cụ và khiên | [sword.gd](../scripts/player/model/sword.gd), [pickaxe.gd](../scripts/player/model/pickaxe.gd), [shield.gd](../scripts/player/model/shield.gd) | Gốc cầm được gắn vào tay tại `_mount_tools` trong traveler_model.gd |
| Hình học từng khớp | [voxel_part.gd](../scripts/player/model/voxel_part.gd) | `b(x,y,z,w,h,d,màu)` tô hộp nhỏ. `finish` bỏ mặt khuất và gộp mesh |
| Vân block địa hình | [ground.gdshader](../shaders/terrain/ground.gdshader), [greedy_mesh.gd](../scripts/voxel/greedy_mesh.gd) | `UV.x` là ID block. Vân 16 × 16 dùng vị trí thế giới, giảm chi tiết khi thu nhỏ |

Ví dụ thêm một dây chuyền mới. Tạo lớp con theo `scripts/items/jade.gd`, giữ đúng ô `neck`, đăng ký vào `TYPES` trong `equipment.gd`, rồi vẽ kiểu ngọc mới trong `Outfit.torso`. Khóa dùng lại mesh thân đã bao gồm ô cổ. Nếu thêm một ô hoàn toàn mới, hãy đưa nó vào khóa của bộ phận liên quan trong `traveler_model.gd` và kiểm tra bố cục thẻ trang bị. Giữ nguyên ID cũ để đọc được các hồ sơ đã lưu.

[wardrobe_suite.gd](../tests/wardrobe_suite.gd) thử trực tiếp các nút, lưu và hủy bản nháp, tạo nhân vật từ tệp, kiểm tra chỉ số và hoạt ảnh. Khi chạy với `--test`, hồ sơ có tiền tố `test_`.

## Thử trong game

1. Bấm **Vào thế giới**. Camera mở ở góc gần trên cầu. Dấu thoi vàng cho biết đèn nào sẽ nhận phím **F**. Nhấn một lần để bật, nhấn lần nữa để tắt. Đèn phía tây ban đầu tắt, đèn phía đông sáng.
2. Dùng **WASD** để đi và giữ **Shift** để chạy. Đi chéo có cùng tốc độ với đi thẳng. Thử giữ W và xoay bằng **Q/E** để kiểm tra hướng tiến theo góc máy. Nhân vật tự lên bậc cao một block và cần khoảng trống cao hai block.
3. Bấm **Space** để nhảy. Quan sát vệt tròn trên mặt cầu và dáng tay chân. Xuống chỗ nước sâu để bơi, bấm Space để đạp lên. Di chuyển đến gần bờ thấp trước khi nhảy lên bờ.
4. Đi ra phía sau tán cây. Phần cơ thể bị che sẽ hiện màu vàng. Chuột trái với cuốc vẫn kiểm tra đúng khối phía trước theo tia chuột.
5. Lăn chuột chọn độ gần rồi bấm **G** hai lần. Lần đầu mở toàn cảnh, lần sau trở về mức gần đã chọn. Trong toàn cảnh dấu thoi chỉ vị trí nhân vật. Giữ **Ctrl** và kéo chuột trái để xoay. **R** chỉ đưa độ nghiêng về góc chéo trong 0,42 giây. Có thể kéo tiếp giữa hiệu ứng.
6. Nhấn Esc để kiểm tra tạm dừng. Khi quay lại, một lần bấm F hoặc Space đang chờ trước lúc tạm dừng sẽ không tự kích hoạt.

## Tìm đúng file cần sửa

Các đường dẫn tính từ thư mục có `project.godot`. File `probe.gd` đã chuyển thành `player.gd` và giữ UID cũ.

| Muốn thay đổi | File | Nơi chỉnh |
|---|---|---|
| Tốc độ đi và chạy | [player_input.gd](../scripts/player/player_input.gd) | `WALK_SPEED`, `RUN_SPEED`, `motion` |
| Độ cao cú nhảy, trọng lực, lực nổi và bước bậc | [player.gd](../scripts/player/player.gd) | `JUMP_SPEED`, `GRAVITY`, `FLOAT_LEVEL`, `advance`, `_step` |
| Khoảng bấm nhảy trước hoặc sau mép | [jump_window.gd](../scripts/player/jump_window.gd) | `BUFFER` 0,12 giây và `GRACE` 0,10 giây |
| Tên và quy tắc đổi trạng thái | [locomotion.gd](../scripts/player/locomotion.gd) | `State`, `NAMES`, `classify` |
| Tạo hình, tư thế tay chân và bước lên bậc | [traveler_model.gd](../scripts/player/traveler_model.gd) | `_ready`, `animate`, `begin_step`, `reach` |
| Độ gần, xoay, phím R | [iso_camera.gd](../scripts/rendering/iso_camera.gd) | `NEAR_ZOOM`, `toggle_view`, `reset_pitch`, `track` |
| Bóng khi bị che và vệt dưới chân | [behind_wall.gdshader](../shaders/player/behind_wall.gdshader), [landing_shadow.gd](../scripts/rendering/landing_shadow.gd) | Màu `ink`, ngưỡng che trước tâm người, `track` |
| Chọn vật gần nhất bằng F | [player_interaction.gd](../scripts/player/player_interaction.gd) | `nearest`, `_physics_process` |
| Hành vi dùng chung của vật tương tác | [interactable.gd](../scripts/interaction/interactable.gd) | `reach`, `prompt`, `accepts_hit`, `use` |
| Màu, ánh sáng và điều kiện hiện đèn | [bridge_lamp.gd](../scripts/interaction/bridge_lamp.gd) | `_ready`, `sync`, `_refresh` |
| Ghép các hệ thống và hiển thị gợi ý | [valley.gd](../scenes/world/valley.gd), [world_hud.gd](../scenes/ui/world_hud.gd) | `_setup_interactions`, `_sync_lamps`, `_interaction_prompt` |

## Thêm vật tương tác mới

Tạo một file trong `scripts/interaction/` kế thừa `res://scripts/interaction/interactable.gd`. Đặt gốc Node3D tại điểm người chơi cần với tới. Ghi đè `prompt()` để trả lời nhắc và `use()` để thực hiện hành động. Thuộc tính `reach` mặc định là 4,5 block tính từ ngực người chơi. Nếu vật gắn vào một block đặc, kiểm tra chính ô chủ trong `accepts_hit()` giống đèn cầu.

Trong `Valley._setup_interactions`, thêm đối tượng vào cảnh và vào `interaction.targets`. Nếu nó gắn với địa hình, cập nhật trạng thái hiển thị theo `map.changed` và `view.window_changed`. Bộ chọn bỏ qua đối tượng bị ẩn, nằm ngoài tầm hoặc bị tường chắn. Không cần thêm nhánh xử lý phím F vào lớp nhân vật.

## Bản lưu và kiểm tra lỗi

- Bản 0.3.2 giữ seed, phiên bản địa hình và ID block của 0.2.3. Thay đổi địa hình vẫn tự lưu. Khi rời thế giới, trạng thái đèn và vị trí nhân vật được đặt lại.
- Nếu mất đèn trên bản lưu cũ, kiểm tra các cọc tại **(515, 8, 519)** và **(524, 8, 519)** theo thứ tự X, Y, Z. Đặt lại gỗ ở đúng ô và để trống ô ngay trên. Khi chunk được dỡ, đèn ẩn theo.
- [player_suite.gd](../tests/player_suite.gd) kiểm tra hướng đi, nhảy, bơi, đèn, vật cản và tạm dừng. [movement_suite.gd](../tests/movement_suite.gd) kiểm tra bậc, trần thấp và đường chéo qua biên. [camera_suite.gd](../tests/camera_suite.gd) kiểm tra Ctrl, Q/E, R, G, zoom, cài đặt và nạp vùng. Lệnh kiểm tra nằm trong [README](../README.md).

## Hoạt ảnh khớp mềm cho nhân vật và mob

Chân và tay của nhân vật được cắt thành hai đoạn ở gối và khuỷu. Mọi khớp đi qua [bend_rig.gd](../scripts/animation/bend_rig.gd), một bộ lò xo giảm chấn tới hạn: khớp luôn trượt về tư thế đích, không vọt quá và không giật khi đổi từ chạy sang chém, từ rơi sang tiếp đất. Dáng đi nằm trong [biped_gait.gd](../scripts/animation/biped_gait.gd):

- Đùi lắc theo nhịp bước, gối gập khi chân vung lên trước, hông hạ đúng bằng phần chân ngắn lại nên bàn chân trụ không lún.
- Thân đổ về trước khi chạy, vai xoắn ngược nhịp chân, nghiêng vào vòng cua. Đầu bù lại để mắt nhìn ổn định.
- Nhảy thì co gối và giơ tay, rơi thì dang tay. Rơi càng lâu, lúc chạm đất nhún gối càng sâu.
- Đứng yên thì thở, tay đung đưa và đầu thỉnh thoảng nhìn quanh. Cầm vũ khí hay khiên thì tay tự giữ tư thế cầm.

Động tác đánh trong `scripts/player/actions/` vẫn giữ nguyên khung hình và thời điểm chạm. Chúng chỉ ghi tư thế đích vào khung khớp, nên lúc bắt đầu và lúc thu tay tự nối mượt với dáng đi.

Để dùng cho mob hai chân: tạo các Node3D làm khớp, gọi `rig.add("leg_r",[nút])` với các tên `torso, head, arm_r, fore_r, arm_l, fore_l, leg_r, shin_r, leg_l, shin_l`. Mỗi khung gọi `gait.update(yaw,tốc_độ,trạng_thái,delta)`, `gait.pose(rig)` rồi `rig.settle(delta)`. Mob thiếu khớp nào thì bỏ qua khớp đó. Đổi `gait.leg_length` và `gait.waist` theo kích thước mob. Tay khi cầm đồ thì bật `holding`. Chân dài dùng `Part.attach_limb` để cắt đoạn như nhân vật.
