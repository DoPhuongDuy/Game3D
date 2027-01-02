# Giai đoạn 5 · Vật phẩm, kho và chế tạo

## Thử trực tiếp trong thế giới

1. Nhấn **I** xem 9 ô nhanh, 27 ô dự trữ và 7 ô đeo. Ô nhanh đang chọn là tay chính.
2. Nhấn **J** mở **Chế tạo**. Cưa 1 gỗ lấy 4 ván, sang trang 2 chọn **Đóng rương**. Dùng nút − và + để đổi số lượt. Mỗi lần chế tạo đều trừ nguyên liệu, kể cả ở Sáng tạo.
3. Đưa rương lên thanh nhanh, chọn nó và nhấp phải lên sàn để đặt. Nhắm vào rương và nhấp phải để mở. Nhấp trái chuyển cả chồng, nhấp phải chuyển một món. Rương có 18 ô. Có thể di chuyển rương còn đồ. Lấy hết đồ trước khi tháo dỡ.
4. Chọn ô nhanh rồi nhấn **H** để thả một món hoặc **Shift + H** để thả cả chồng. **L** nhặt chồng gần nhất trong 2,5 ô nếu đường nhìn thông thoáng và túi đủ chỗ.
5. Dùng 2 đá để đãi 1 quặng. Đặt lò rèn, bật lò rồi đứng trong phạm vi 4 ô. Dùng 1 quặng và 1 gỗ để luyện 2 thỏi sắt. Dệt 3 sợi thành 1 vải. Dùng sắt và vải để rèn giáp.
6. Cầm quả rừng và nhấp phải khi bị thương để hồi tối đa 20 máu. Khi đầy máu sẽ giữ nguyên quả. Cuốc chim đào trong một lần chạm. Cầm gỗ hoặc ván và nhấn **K** để mở xưởng đục.

![Bảng chế tạo trong Debug](che-tao.png)

![Gửi và lấy đồ trong rương](ruong.png)

![Vật phẩm rơi và phím nhặt](do-roi.png)

## Đọc code theo luồng xử lý

| Thành phần | Đầu vào và kết quả |
|---|---|
| `data/items.tres` và `scripts/inventory/item_database.gd` | Resource chứa mã trang bị, mã kiểu nội thất, vật liệu, thức ăn, vật phẩm nhiệm vụ và quy tắc công cụ. |
| `scripts/inventory/items.gd` | `code(key)` tra mã số. `definition(id)` trả bản sao thông tin từ Resource, danh mục voxel, trang bị hoặc nội thất. Tên hiển thị chỉ để vẽ và thông báo. |
| `scripts/inventory/backpack.gd` và `stacks.gd` | Mỗi ô là `Vector2i(id, số_lượng)`. Ô rỗng là `Vector2i.ZERO`. Gộp và tách trên bản sao trước khi ghi. |
| `scripts/player/loadout.gd` và `scripts/inventory/item_actions.gd` | Đổi trang bị cập nhật hình cầm và chỉ số. Quy tắc công cụ và thức ăn sử dụng mã và thuộc tính. |
| `scenes/ui/craft_panel.gd` → `scripts/inventory/crafting.gd` | 22 công thức. `plan` tính kho dự kiến, `make` kiểm tra lại lò, nguyên liệu và chỗ trống rồi ghi kho. |
| `scripts/building/builder.gd` → `scenes/ui/chest_panel.gd` → `scripts/inventory/cargo.gd` | Kiểm tra tầm với, mở đúng rương theo UID, chuyển đồ giữa hai kho. |
| `scripts/inventory/ground_items.gd` | Kiểm tra mặt đất và tầm nhặt. Dựng lại mô hình từ danh sách đồ rơi. |
| `scripts/save/inventory_store.gd` | Ghi túi, hình đục và mục `[cargo]` trong `inventory.cfg` của thế giới. Sau khi thành công mới báo cho nhân vật và giao diện. Bản cũ thiếu mục này sẽ bắt đầu với kho ngoài và đồ rơi rỗng. Tránh mở lại bằng bản game cũ vì nó có thể bỏ qua dữ liệu mới khi ghi. |

## Dùng lại cho NPC, nhà và dungeon

Ví dụ trong hàm đã có `store` của thế giới và `pos` là vị trí hợp lệ.

```gdscript
# Tra mã cố định và lấy mô tả cho giao diện.
var items = preload("res://scripts/inventory/items.gd")
var iron := items.code("iron")
var info := items.definition(iron)

# Đọc bản sao kho NPC. Khi cất, chỉ số 0 là ô nhanh đầu tiên của người chơi.
var slots := store.cargo.contents("npc:smith")
var sent := store.cargo.transfer(store, "npc:smith", true, 0, 1)

# Tạo một vật phẩm nhiệm vụ ở vị trí do dungeon cung cấp.
var reward := Vector2i(items.code("pine_seal"), 1)
var spawned := store.cargo.spawn_loot(store, reward, pos)
```

Dùng khóa riêng như `house:BT-1`, `npc:smith`, `dungeon:gate` hoặc UID số của rương. Đọc lại `store.cargo` sau giao dịch vì đối tượng cũ đã được thay thế. Bên gọi quyết định khi nào được trao thưởng. Kiểm tra giá trị trả về trước khi đánh dấu đã trao.

Giữ nguyên mã đã dùng trong bản lưu. Ví dụ gỗ là 5, kiếm là 1004, rương là 2011 và sắt là 3001. Mẫu tự đục dùng mã từ 10000 trong từng thế giới, đi kèm dữ liệu hình. Không dùng riêng mã mẫu để sao chép sang thế giới khác.

## Phạm vi và kiểm thử

Chưa áp dụng hao mòn công cụ. NPC, nhà và dungeon đã có thể dùng chung kho và dữ liệu. Hội thoại, tiến trình nhiệm vụ và quy tắc sinh chiến lợi phẩm do hệ thống tương ứng quyết định.

`tests/items_suite.gd` được gọi từ `tests/suite.gd`. Chạy Godot Debug với đối số người dùng `--test --capture` trên thư mục dữ liệu thử riêng để kiểm tra ID, toàn bộ công thức, kho đầy, di chuyển rương, lưu hình đục, thả và nhặt đồ, dữ liệu hỏng và giao diện thật. Ảnh thử nằm trong `user://Preview/`.
