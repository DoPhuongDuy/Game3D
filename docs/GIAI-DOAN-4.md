# Bến Thông 0.4.0 · Xây nhà và kiểm tra mã nguồn

## Xây nhà từ vật phẩm

Chạy `project.godot` trong Godot Debug. Nhấn **B** để dùng góc nhìn thứ nhất, **F5** đổi lại. Có thể đặt đồ ở cả hai góc nhìn.

1. Trong Sáng tạo, danh mục nội thất chỉ cấp sẵn giường, đèn lồng và lò rèn. Đồ đã tạo từ các bản trước tiếp tục đọc được. Cầm gỗ hoặc ván rồi nhấn **K** để làm các món khác.
2. Chọn loại rồi chọn hình. Nhấn **Lưu hình** để thêm bản riêng vào nhóm. Chọn số lượng rồi **Nhận đồ** để tạo vật phẩm. Giới hạn là số khối ở ô đang chọn. Trong Sinh tồn mỗi món dùng một khối. Khi kho không đủ chỗ, toàn bộ giao dịch bị hủy.
3. Dùng ván làm sàn 5 × 5. Đặt tường cao hai ô quanh mép, chừa cửa cao hai ô. Chọn cửa trên thanh nhanh, xoay bằng **F** và nhấp phải để đặt. Trỏ vào cửa rồi nhấp phải để mở.
4. Lắp cửa sổ, bố trí nội thất, chừa khoảng đi lại và lợp mái. **M** chọn đồ cần dời, **F** xoay, chuột phải xác nhận và **Esc** hủy. Chuột trái tháo đồ.
5. Thử mở lại thế giới sau khi nhận và sau khi đặt. Đồ đục trả phí vẫn giữ hình khi thu hồi. Những vật cũ có biên lai vật liệu tiếp tục hoàn theo giá đã lưu.

![Thư viện](mau-duc.png)

Bản này cho đào gỗ, đá, đất và cỏ bằng công cụ thường để lấy nguyên liệu. Sàn dưới đồ được bảo vệ cho đến khi dời hoặc tháo đồ. Vật đặt miễn phí không sinh vật liệu khi tháo. Kho đầy thì thao tác hoàn trả bị từ chối và công trình còn nguyên. Phiêu lưu và Quan sát không cho sửa công trình.

## Đọc code theo luồng xử lý

Trong Godot, chọn tệp rồi tìm tên hàm trong bảng bên trái. Các dòng `##` mô tả đầu vào và kết quả. Các dòng `#` giải thích bước xử lý nằm ngay dưới.

```text
Valley._ready
  ├─ World → Plot
  ├─ BlockTool → InventoryStore → Backpack
  └─ Builder → Placement + Housing + các Furniture đang hiện
       ↑                                     ↓
     phím, chuột                       WorldHUD

K → PatternLibrary → CarvingPanel → Workshop.finish
  → InventoryStore.rearrange → FurnitureItems → ô kho
Chuột phải → BlockTool.use_or_place → Builder.place → Placement.put
  → InventoryStore.furnish → Plot.install → Builder.sync → Furniture
Chuột trái → BlockTool.apply_hit → Placement.remove → kho
```

| Điểm dừng nên đặt | Giá trị cần xem | Ai nhận đầu ra |
|---|---|---|
| [Valley._ready](../scenes/world/valley.gd) | `tool.storage`, `builder`, `view` | Builder dùng chung kho và thế giới với công cụ đào |
| [Workshop.finish](../scripts/building/workshop.gd) | Loại mẫu, 512 byte hình và cờ màu | [FurnitureItems](../scripts/inventory/furniture_items.gd) cấp mã, InventoryStore ghi kho |
| [Builder.place](../scripts/building/builder.gd) | Ô trúng, hướng mặt, ID vật dời và góc xoay | Placement nhận mã mẫu, ô neo và hướng |
| [Catalog.footprint](../scripts/building/catalog.gd) | Mảng ô của một mẫu sau xoay | Placement kiểm tra từng ô, Plot lập chỉ mục |
| [Placement.check và put](../scripts/building/placement.gd) | Chuỗi rỗng khi hợp lệ, thông báo lỗi khi bị chặn | Bóng xem trước và lần bấm xác nhận dùng chung quy tắc |
| [Materials.change](../scripts/building/materials.gd) | Bản sao mảng ô kho hoặc mảng rỗng khi thất bại | InventoryStore chỉ nhận giao dịch đủ vật liệu và chỗ trống |
| [InventoryStore.exchange, furnish, _read](../scripts/save/inventory_store.gd) | `items`, `cost`, `records`, `locked` | Kho nhận số lượng mới sau khi ghi, Builder nhận tín hiệu đổi vật thể |
| [Plot.install](../scripts/building/plot.gd) | `occupied`, `supports`, `receipts` | World kiểm tra ô bị chiếm, Placement tra giá hoàn |
| [Furniture.setup](../scripts/building/furniture.gd) và [get_mesh](../scripts/building/furniture_mesh.gd) | ID, hướng, trạng thái, hộp va chạm và màu đỉnh | Cảnh nhận StaticBody3D, bảng chọn dùng lại mesh để vẽ biểu tượng |
| [Housing._room và refresh](../scripts/building/housing.gd) | `houses`, `reason`, `area`, `roof`, `quality` | [WorldHUD](../scenes/ui/world_hud.gd) hiện nhà gần nhất, hệ thống cư trú sau này có thể nghe `changed(homes)` |

Mục `bag.designs` trong inventory.cfg giữ mẫu đang ở kho. Sau khi đặt, dữ liệu đi theo vật thể trong `building.objects`. Màu của mẫu trang trí được tạo lại từ các hộp trong `furniture_mesh.gd`. Lưới 16³ có thể làm tròn những chi tiết mỏng.

## Thư viện hình và tệp JSON

[PatternFiles](../scripts/building/pattern_files.gd) đọc và ghi `user://mau-duc/<kind>/` dùng chung giữa các thế giới. **Xuất tệp** dùng đường dẫn tự chọn. **Nhập tệp** hoặc thả một tệp vào thư viện sẽ tạo bản sao trong nhóm theo trường `kind`. Chỉ nhập tệp JSON mẫu đục tối đa 32 KiB.

- `format` là `ben-thong-shape-1`. `name` dài 1–32 ký tự.
- `kind` là `solid`, `stairs`, `chair`, `table`, `shelf`, `door`, `window` hoặc `fence`. `colored` là giá trị boolean dùng bảng màu của mẫu trang trí.
- `layers` chứa 16 lớp theo Y từ dưới lên. Mỗi lớp có 16 hàng theo Z, mỗi hàng có 16 ký tự theo X. Dùng `#` cho ô đặc, `.` cho ô trống. Giữ ít nhất một ô đặc.

## Tệp đầu ra và khôi phục

Với seed 3508 và địa hình phiên bản 1, dữ liệu thường ở `%APPDATA%\Game3D\Preview\worlds\pine_v1_3508\`. Xem cách ghép đường dẫn trong `Valley._ready`.

- Các tệp `x_y_z.vxc` giữ phần voxel khác địa hình gốc. Vôi có ID 14 và ngói có ID 15.
- `inventory.cfg` giữ các ô kho và phần `[building]` phiên bản 1. `objects` lưu ID, mẫu, ô neo, số lần xoay 90°, trạng thái bật/mở và cờ đã trả phí. `serial` cấp ID tiếp theo. `receipts` ghi giá của voxel do người chơi đặt từ 0.4.0.
- Với voxel, `[pending]` giữ ô, ID dự kiến, giá và kho sau thay đổi. Nếu mở lại giữa hai lần ghi, chỉ khi chunk đã chứa đúng ID mới áp dụng kho và biên lai mới. Với vật thể, kho và bố trí cùng nằm trong một lần thay tệp.
- Sao lưu cả thư mục thế giới trước khi dùng lại bản cũ. Bản cũ không biết hai ID mới và có thể xóa phần `[building]` khi ghi kho. Ô từ trước 0.4.0 chưa có biên lai nên không hoàn vật liệu theo biên lai cho chúng.

## Giới hạn hiện tại và cách kiểm tra

Nhà được tính lại từ cửa trong vùng đã tải. Mã `BT-<ID cửa>` dựa trên cửa được xét đầu tiên, có thể đổi nếu tháo hoặc thay cửa. Một phòng tính trên một cao độ, từ 6 đến 512 ô, cần 2 ô trống và vách kín cao 2 ô. Đặt ngưỡng ở `Housing.min_area` và `MAX_AREA`. Mái cộng một điểm khi mọi ô trong phòng có gỗ, ván, đá, vôi hoặc ngói ở độ cao 2–8 ô phía trên. Có nội thất cộng thêm một điểm. Cầu thang và hàng rào không cộng điểm nội thất. Hệ thống chưa gộp các tầng thành một căn nhà nhiều tầng.

Giường, bàn, ghế và kệ phục vụ bố trí và chấm điểm. Lò rèn có thể bật hoặc tắt lửa. Ngủ, ngồi, chế tạo và phân nhà cho NPC chưa được triển khai.

Bộ thử [suite.gd](../tests/suite.gd) gọi [building_suite.gd](../tests/building_suite.gd). Chạy từ thư mục chứa project.godot với Godot trong PATH.

```powershell
godot --headless --path . -- --test
godot --path . -- --test --capture
```

Kiểm tra dòng cuối `FAILURES=0` và tìm lỗi GDScript. Hai thông báo lỗi do thử cảnh thiếu và phím F8 là có chủ đích. Lệnh có `--capture` tạo thêm ảnh `user://test_building.png`, `user://test_house.png`, `user://test_roof.png`. Cảnh thử dùng thế giới tạm, hồ sơ thử và thư mục riêng cho phép thử ghi đĩa.
