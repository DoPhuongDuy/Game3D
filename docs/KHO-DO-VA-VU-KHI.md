# Bến Thông 0.3.3 · Kho đồ và vũ khí

## Mở quyền đập từng block

Toàn bộ 13 loại khối đặc đang khóa, gồm cả khối người chơi đặt. Dấu * trên thanh nhanh nhắc rằng khối này đặt xuống sẽ không thể đập lại. Để chỉ cho đập đá, mở [da.gd](../scripts/voxel/blocks/da.gd) và thay dòng cuối thành

```gdscript
	breakable = true
```

Lưu file và chạy lại project với F5. Xuất lại EXE nếu chơi bản đóng gói. Các loại khác giữ nguyên. Cờ được đọc từ lớp của loại khối nên có hiệu lực với cả thế giới đã lưu. Không đổi ID trong file hay xóa thư mục bản lưu. Tầng Y=0 và không khí luôn được bảo vệ.

[Lớp gốc](../scripts/voxel/blocks/khoi.gd) mặc định khóa. [World.can_break](../scripts/world/the_gioi_lon.gd) kiểm tra quyền trước khi bắt đầu và lúc cuốc chạm. Có thể ghi đè `can_remove` để hạn chế thêm. Chỉ chuột trái khi cầm cuốc mới đào, X chỉ vung cuốc. Từ chối trước khi vung sẽ không tốn thể lực.

## Vật phẩm và kho kiểu Minecraft

Mọi thứ trong kho đều là vật phẩm: khối, cuốc, vũ khí, giáp và trang sức. Mỗi ô là `Vector2i(mã, số lượng)`, ô trống là (0, 0). Mã dưới 256 là ID khối, mã từ 1000 trở lên là đồ theo thứ tự trong `Equipment.TYPES` ([items.gd](../scripts/inventory/items.gd)). Chỉ thêm đồ mới vào **cuối** danh sách đó để mã trong bản lưu cũ không đổi nghĩa. Khối chồng tới 64, đồ mỗi ô một món.

- [backpack.gd](../scripts/inventory/backpack.gd) có 43 ô: 0–8 là thanh công cụ, 9–35 là ô chứa, 36–42 là ô đeo `head, chest, off, neck, ears, wrist, finger`. Ô đang chọn trên thanh là tay chính. Tay trái (`off`) nhận mọi thứ. Các ô đeo khác chỉ nhận đúng loại. Mọi phép thêm, bớt, chuyển, tráo, đổi tay, mặc và tháo trả về mảng mới.
- [inventory_store.gd](../scripts/save/inventory_store.gd) ghi inventory.cfg phiên bản 2 kèm ô đang chọn. Bản lưu phiên bản 1 (21 ô) được tự chuyển: 7 ô nhanh giữ chỗ, dự trữ dời xuống từ ô 10. Lần đầu, đồ trong hồ sơ ở Home được đưa vào kho: món đang mặc lên ô đeo, vũ khí tay chính lên thanh công cụ, đồ dự trữ vào ô chứa. Sau đó, nếu ở Home đổi đồ đang mặc, kho tráo lại bằng món có sẵn chứ không tạo thêm. Khi kho đổi, tín hiệu `changed` báo cho nhân vật.
- [player.gd](../scripts/player/player.gd) phản chiếu kho lên người bằng `Equipment.mirror`, dựng lại mô hình và chỉ số, rồi lưu hồ sơ để màn Nhân vật hiện đúng. Chỉ món nằm đúng ô mới cộng chỉ số: khiên ở tay trái cộng giáp, vũ khí ở tay trái thì không cộng công. V đổi đồ giữa hai tay.
- [inventory_panel.gd](../scenes/ui/inventory_panel.gd) dùng kéo thả: chuột trái kéo cả chồng, chuột phải kéo một vật, Shift + bấm để mặc, tháo hoặc chuyển nhanh, trỏ vào món rồi nhấn 1–9 để đưa lên thanh. Vật chỉ rời ô nguồn khi thả và lưu xong. [stack_icon.gd](../scenes/ui/stack_icon.gd) vẽ chung biểu tượng khối và đồ.
- Chuột phải trong [block_tool.gd](../scripts/voxel/block_tool.gd): dùng vật đang trỏ, nếu không thì mặc giáp hoặc trang sức đang cầm, nếu không thì đặt khối ở tay chính, tay chính cầm đồ thì đặt khối ở tay trái.


## Tầm đánh và hướng đối tượng

| Lớp con của [Weapon](../scripts/items/weapon.gd) | Tầm ngang | Góc quét | Nhịp |
|---|---:|---:|---|
| [Dao găm](../scripts/items/dagger.gd) | 1,25 block | 78° | Cắt, đâm |
| [Kiếm bạc](../scripts/items/sword.gd) | 2,25 block | 115° | Chém, chém ngược, bổ |
| [Thương dài](../scripts/items/spear.gd) | 3,5 block | 38° | Đâm thẳng |

Đứng giữa cầu, nhấn T gọi ba bia tập rồi X để đánh. Đừng di chuyển khi so sánh. Bia đặt ở 1, 2 và 3 block. Dao trúng một bia, kiếm trúng hai và thương trúng ba. Có thể nhấp vào bia để đổi hướng. T cất bia. Mỗi bia hiện lượng sát thương nhận được. Bản này chưa có AI quái hoặc chế tạo.

Để chỉnh thương, mở [spear.gd](../scripts/items/spear.gd), sửa `reach` tính theo block và `arc` tính theo độ. Mốc `contact` là tỉ lệ thời gian ra đòn từ 0 đến 1. Thanh so sánh trong kho, cung dưới chân và kiểm tra trúng dùng chung thông số. [Melee](../scripts/combat/melee.gd) tính từ trục nhân vật đến tâm ngang của từng mục tiêu lúc chạm. Mục tiêu phải nằm trong cung, lệch cao không quá 1,25 block và không có vách chắn ngang ngực. Mỗi mục tiêu hợp lệ nhận sát thương một lần mỗi nhát.

Muốn thêm một loại vũ khí, tạo file kế thừa `weapon.gd` theo mẫu dao găm, dùng ID mới và đăng ký lớp trong `Equipment.TYPES`. Khai báo cùng số phần tử cho `moves`, `costs`, `seconds` và `names`. Ghi đè `draw` để vẽ mẫu voxel, `contains` nếu cần quy tắc trúng riêng. Với hồ sơ đã có danh sách vật phẩm, cấp ID mới vào `reserve` khi nâng phiên bản. Mục tiêu mới tham gia nhóm `melee_targets`, đặt gốc ở chân và viết `receive_hit(power, source)` như [bia tập](../scripts/combat/practice_dummy.gd).

## Chỉnh hoạt ảnh

| Nơi sửa | Vai trò |
|---|---|
| [sword.gd](../scripts/player/actions/sword.gd) | Ba nhát kiếm kéo dài 0,66, 0,62 và 1,0 giây. Thể lực lần lượt là 12, 12 và 22 |
| [mining.gd](../scripts/player/actions/mining.gd) | Nâng cuốc, gập thân, chạm đất và bật lại |
| [punch.gd](../scripts/player/actions/punch.gd) | Đấm khi tay trống |
| [action_motion.gd](../scripts/player/actions/action_motion.gd) | Đồng hồ, mốc chạm, nội suy các khớp, độ cao mục tiêu |
| [blade_trail.gd](../scripts/player/actions/blade_trail.gd) | Vệt sáng bám theo hai điểm trên lưỡi kiếm |
| [player.gd](../scripts/player/player.gd) | Khóa hướng khi vung, giảm tốc, nối đòn, trừ thể lực |
| [traveler_model.gd](../scripts/player/traveler_model.gd) | Gắn mesh vào tay và dùng chung bộ khớp giữa Home và cảnh chơi |

Mỗi hàng tư thế có mốc tiến độ từ 0 đến 1, góc eo XYZ, góc vai chính XYZ, góc cổ tay, góc tay phụ, độ chùng và góc bước. Góc tính bằng độ. Mỗi đòn có bốn pha: **lấy đà** sâu (xoắn eo, kéo vũ khí ra sau, dồn trọng tâm về chân sau), **giữ đà** một nhịp ngắn, **chém** vụt qua điểm chạm, rồi **theo đà** thật sâu sang phía bên kia. [action_motion.gd](../scripts/player/actions/action_motion.gd) tăng tốc đoạn ngay trước điểm chạm (`t²`) và hãm dần đoạn theo đà, nên lực dồn vào một khoảnh khắc. Ngay sau điểm chạm, đòn khựng lại `HITSTOP` giây như vừa va vào vật cứng. Đặt mốc chạm trùng một hàng khung hình để đường tăng tốc kết thúc đúng lúc chạm. Có thể bấm nối trong lúc thu kiếm hoặc trong 0,32 giây sau khi thu xong. Chỉ ghi nhớ một lần bấm. Chạy không tốn thể lực, thể lực chỉ dành cho đòn đánh.


## Chỉnh kho và thao tác với đất

- [block_tool.gd](../scripts/voxel/block_tool.gd) kiểm tra tay, tia nhìn và tầm 3,5 block từ ngực tới tâm khối. Cuốc tốn 6 thể lực, chạm ở 64% của 0,82 giây. Đổi mục tiêu bằng cách rê chuột không làm đổi ô đang đào. Mở kho, tạm dừng, mất tiêu điểm hoặc thay đổi ô trước khi chạm sẽ hủy yêu cầu. Thể lực của động tác đã bắt đầu vẫn bị trừ.
- [inventory_store.gd](../scripts/save/inventory_store.gd) ghi inventory.cfg trong thư mục thế giới. Khi thay đổi địa hình, ghi cả kho cũ, kho dự kiến và ô đích trước khi ghi chunk. Lúc đọc lại, kiểm tra ô trong chunk để biết dùng kho nào. Lần ghi tiếp theo thay bản ghi cũ. Nếu đọc lỗi, khóa thay đổi thay vì ghi đè. Sao lưu toàn bộ thư mục thế giới cùng lúc khi game đã đóng.
- [action_inventory_suite.gd](../tests/action_inventory_suite.gd) kiểm tra bằng dữ liệu riêng và nhấp chuột trực tiếp trên giao diện. Chạy theo lệnh trong [README](../README.md).
