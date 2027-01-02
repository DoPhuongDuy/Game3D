# Bến Thông 0.4.0 · Xây nhà và kiểm tra mã nguồn

## Thử một căn nhà trong game

Mở `build/Ben-Thong-0.4.0.exe` hoặc chạy `project.godot` bằng Godot 4.5.1. Trong **Cài đặt**, chọn **Sáng tạo** nếu muốn thử các mẫu miễn phí. Chọn **Vào thế giới**. Nhà trong hai ảnh dưới đây thuộc thế giới kiểm thử riêng, không tự xuất hiện trong vùng lưu cá nhân.

1. Tìm nền phẳng bên cầu. Bấm **B**. Ở trang **Kết cấu**, chọn **1** để ghép sàn ván 5 × 5. Mỗi lần nhấp trái đặt một ô. Bóng xanh cho biết đặt được. Nếu bóng đỏ, xem lý do ở bên phải bảng.
2. Xây tường hai lớp quanh mép sàn bằng mẫu **4**. Để trống cả hai ô theo chiều cao ở giữa một cạnh. Phần bên trong còn 3 × 3 ô.
3. Dùng **7** để đặt cửa đúng khoảng trống. Dùng **F** cho cánh song song với tường. Chừa khoảng trống ở hai phía, có nền hoặc bậc bước xuống. Khi phòng hợp lệ, HUD hiện mã nhà và diện tích.
4. Muốn lắp cửa sổ, tháo một khối ở hàng trên bằng chuột phải. Chọn **8** và lắp trên khối còn lại. Kiểm tra mã nhà biến mất khi tường hở và trở lại khi lắp xong.
5. Nhấn **Tab**, chọn giường, bàn, ghế hoặc đèn. Chừa lối đi và ít nhất hai ô trống. Trỏ vào đồ, bấm **M** rồi **F** để xoay. Bấm trái ngay trên đồ cũ để xoay tại chỗ hoặc vào vị trí mới để dời. Bấm phải để hủy dời.
6. Về trang đầu. Lợp ngói bằng **5**, dùng tường và dầm làm điểm tựa. Có thể xếp thành từng bậc. Phòng có nội thất và đầy đủ mái đạt 3/3.
7. Bấm **B** để thoát xây. Nhấp phải vào cửa, đèn lồng hoặc lò rèn để đổi trạng thái. Mở lại thế giới để kiểm tra trạng thái được phục hồi. F5 trong lúc chơi chuyển sang góc nhìn thứ nhất để xem bên trong nhà có mái.

![Bảng xây và nội thất trong căn nhà thử](nha-noi-that.png)

![Mái ngói và bậc thềm của cùng căn nhà](nha-mai-ngoi.png)

## Bảng mẫu và chi phí Sinh tồn

| Phím | Kết cấu | Giá mỗi lần | Trang thứ hai | Giá mỗi lần |
|---|---|---|---|---|
| 1 | Sàn ván | 1 ván, hết ván dùng 1 gỗ | Cầu thang | 1 gỗ |
| 2 | Cột gỗ | 1 gỗ | Hàng rào | 1 gỗ |
| 3 | Đá | 1 đá | Giường | 3 gỗ |
| 4 | Tường vôi | 1 đất | Bàn ăn | 2 gỗ |
| 5 | Mái ngói | 1 đá | Ghế | 1 gỗ |
| 6 | Đất | 1 đất | Đèn lồng | 1 gỗ |
| 7 | Cửa gỗ | 2 gỗ | Lò rèn | 3 đá |
| 8 | Cửa sổ | 1 gỗ | Kệ sách | 2 gỗ |

Lăn chuột để duyệt 16 mẫu. Giữ Ctrl và lăn để zoom. Trong chế độ xây, nhấp phải tháo thứ đang trỏ. Nếu đang dời, lần nhấp phải đầu tiên hủy dời. Esc lần lượt hủy dời, đóng bảng xây rồi mới tạm dừng. Có thể gán lại B, Tab, F và M ở trang **Phím tắt**.

Bản này cho đào gỗ, đá, đất và cỏ bằng công cụ thường để lấy nguyên liệu. Sàn dưới đồ được bảo vệ cho đến khi dời hoặc tháo đồ. Vật đặt miễn phí không sinh vật liệu khi tháo. Kho đầy thì thao tác hoàn trả bị từ chối và công trình còn nguyên. Phiêu lưu và Quan sát không cho sửa công trình.

## Đọc code theo luồng xử lý

Trong Godot, chọn tệp rồi tìm tên hàm trong bảng bên trái. Các dòng `##` mô tả đầu vào và kết quả. Các dòng `#` giải thích bước xử lý nằm ngay dưới.

```text
Valley._ready
  ├─ World → Plot
  ├─ BlockTool → InventoryStore → Backpack
  └─ Builder → Placement + Housing + các Furniture đang hiện
       ↑                                     ↓
     phím, chuột                       BuildPalette / HUD

Nhấp chuột → BlockTool._unhandled_input → Builder.handle
  → Builder._physics_process → BlockTool.pick → Builder._execute
  → Placement.check → Placement.put hoặc remove
       ├─ voxel → InventoryStore.exchange → World.edit → chunk .vxc
       │                                    → changed → mesh + collider
       └─ đồ → InventoryStore.furnish → Plot.install → structures_changed
                                                   → Builder.sync → Furniture
  → Housing.refresh → houses → BuildPalette._draw
```

| Điểm dừng nên đặt | Giá trị cần xem | Ai nhận đầu ra |
|---|---|---|
| [Valley._ready](../scenes/world/valley.gd) | `tool.storage`, `builder`, `view` | Builder dùng chung kho và thế giới với công cụ đào |
| [Builder.handle và _execute](../scripts/building/builder.gd) | `action`, `hit.cell`, `hit.normal`, `moving`, `turn` | Placement nhận mã mẫu, ô neo và hướng |
| [Catalog.footprint](../scripts/building/catalog.gd) | Mảng ô của một mẫu sau xoay | Placement kiểm tra từng ô, Plot lập chỉ mục |
| [Placement.check và put](../scripts/building/placement.gd) | Chuỗi rỗng khi hợp lệ, thông báo lỗi khi bị chặn | Bóng xem trước và lần bấm xác nhận dùng chung quy tắc |
| [Materials.change](../scripts/building/materials.gd) | Bản sao mảng ô kho hoặc mảng rỗng khi thất bại | InventoryStore chỉ nhận giao dịch đủ vật liệu và chỗ trống |
| [InventoryStore.exchange, furnish, _read](../scripts/save/inventory_store.gd) | `items`, `cost`, `records`, `locked` | Kho nhận số lượng mới sau khi ghi, Builder nhận tín hiệu đổi vật thể |
| [Plot.install](../scripts/building/plot.gd) | `occupied`, `supports`, `receipts` | World kiểm tra ô bị chiếm, Placement tra giá hoàn |
| [Furniture.setup](../scripts/building/furniture.gd) và [get_mesh](../scripts/building/furniture_mesh.gd) | ID, hướng, trạng thái, hộp va chạm và màu đỉnh | Cảnh nhận StaticBody3D, bảng chọn dùng lại mesh để vẽ biểu tượng |
| [Housing._room và refresh](../scripts/building/housing.gd) | `houses`, `reason`, `area`, `roof`, `quality` | [BuildPalette](../scenes/ui/build_palette.gd) hiện nhà gần nhất, hệ thống cư trú sau này có thể nghe `changed(homes)` |

**Ví dụ theo dõi một chiếc giường.** Bắt đầu với 16 gỗ. Chọn giường, kiểm tra `footprint` trả hai ô và `Materials.change` trả kho còn 13 gỗ. Sau khi đặt, hai ô trong `occupied` cùng trỏ tới một ID. Dời giường giữ nguyên ID, vẫn còn 13 gỗ. Tháo từ đầu hoặc chân giường đều trả kho về 16. Xem ca `_persistence` trong [building_suite.gd](../tests/building_suite.gd).

## Tệp đầu ra và khôi phục

Với seed 3508 và địa hình phiên bản 1, dữ liệu thường ở `%APPDATA%\Game3D\Preview\worlds\pine_v1_3508\`. Xem cách ghép đường dẫn trong `Valley._ready`.

- Các tệp `x_y_z.vxc` giữ phần voxel khác địa hình gốc. Vôi có ID 14 và ngói có ID 15.
- `inventory.cfg` giữ các ô kho và phần `[building]` phiên bản 1. `objects` lưu ID, mẫu, ô neo, số lần xoay 90°, trạng thái bật/mở và cờ đã trả phí. `serial` cấp ID tiếp theo. `receipts` ghi giá của voxel do người chơi đặt từ 0.4.0.
- Với voxel, `[pending]` giữ ô, ID dự kiến, giá và kho sau thay đổi. Nếu mở lại giữa hai lần ghi, chỉ khi chunk đã chứa đúng ID mới áp dụng kho và biên lai mới. Với vật thể, kho và bố trí cùng nằm trong một lần thay tệp.
- Sao lưu cả thư mục thế giới trước khi dùng lại bản cũ. Bản cũ không biết hai ID mới và có thể xóa phần `[building]` khi ghi kho. Ô từ trước 0.4.0 chưa có biên lai nên công cụ B không hoàn vật liệu cho chúng.

## Giới hạn hiện tại và cách kiểm tra

Nhà được tính lại từ cửa trong vùng đã tải. Mã `BT-<ID cửa>` dựa trên cửa được xét đầu tiên, có thể đổi nếu tháo hoặc thay cửa. Một phòng tính trên một cao độ, từ 6 đến 512 ô, cần 2 ô trống và vách kín cao 2 ô. Đặt ngưỡng ở `Housing.min_area` và `MAX_AREA`. Mái cộng một điểm khi mọi ô trong phòng có gỗ, ván, đá, vôi hoặc ngói ở độ cao 2–8 ô phía trên. Có nội thất cộng thêm một điểm. Cầu thang và hàng rào không cộng điểm nội thất. Hệ thống chưa gộp các tầng thành một căn nhà nhiều tầng.

Giường, bàn, ghế và kệ phục vụ bố trí và chấm điểm. Lò rèn có thể bật hoặc tắt lửa. Ngủ, ngồi, chế tạo và phân nhà cho NPC chưa được triển khai.

Bộ thử [suite.gd](../tests/suite.gd) gọi [building_suite.gd](../tests/building_suite.gd). Chạy từ thư mục chứa project.godot với Godot trong PATH.

```powershell
godot --headless --path . -- --test
godot --path . -- --test --capture
```

Kiểm tra dòng cuối `FAILURES=0` và tìm lỗi GDScript. Hai thông báo lỗi do thử cảnh thiếu và phím F8 là có chủ đích. Lệnh có `--capture` tạo thêm ảnh `user://test_building.png`, `user://test_house.png`, `user://test_roof.png`. Cảnh thử dùng thế giới tạm, hồ sơ thử và thư mục riêng cho phép thử ghi đĩa.
