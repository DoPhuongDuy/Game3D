# Bến Thông · Hướng dẫn đọc mã giai đoạn 2

Mở `Game3D/project.godot` bằng Godot 4.5.1 Standard và nhấn F5. Thư mục gốc trong bảng dưới là `Game3D/`, cũng là `res://` trong Godot.

## Tôi muốn sửa chỗ nào?

| Mục tiêu | Mở file | Điểm bắt đầu |
|---|---|---|
| Đổi màu, tên, phím số của cỏ | [co.gd](../scripts/voxel/blocks/co.gd) | Hàm khởi tạo và `face_color` |
| Đổi quy tắc mặc định của các khối | [khoi.gd](../scripts/voxel/blocks/khoi.gd) | `breakable`, `can_remove`, `can_receive` |
| Đăng ký loại mới | [danh_muc.gd](../scripts/voxel/blocks/danh_muc.gd) | `TYPES` |
| Sửa sông, đồi, cây, cầu | [dia_hinh.gd](../scripts/world/dia_hinh.gd) | `river`, `elevation`, `cap`, `_decorate` |
| Đổi seed cho thế giới khác | [catalog.json](../data/catalog.json) | `location.pine.fields.seed` |
| Đọc ID ở địa chỉ bất kỳ | [the_gioi_lon.gd](../scripts/world/the_gioi_lon.gd) | `get_block` chỉ đọc chunk đang nạp |
| Tính địa chỉ | [chunk.gd](../scripts/world/chunk.gd) | `address` và `offset` |
| Xem thứ tự nạp, bỏ và vẽ | [hang_doi.gd](../scripts/world/hang_doi.gd), [hien_thi_chunk.gd](../scripts/world/hien_thi_chunk.gd) | `advance`, `focus`, `_commit` |
| Sửa đường nối | [luoi_chunk.gd](../scripts/world/luoi_chunk.gd), [greedy_mesh.gd](../scripts/voxel/greedy_mesh.gd) | Sao chép vành đệm, quét và ghép mặt |
| Đổi hành vi chuột | [block_tool.gd](../scripts/voxel/block_tool.gd) | `pick`, `apply_hit` |
| Kiểm tra dữ liệu lưu | [luu_chunk.gd](../scripts/save/luu_chunk.gd) | `read`, `write` |
| Di chuyển và chiều cao nhân vật | [player.gd](../scripts/player/player.gd), [traveler_model.gd](../scripts/player/traveler_model.gd) | `HEIGHT`, `HEAD_CLEARANCE`, `_step`, `begin_step`, `animate` |
| Thử kẹt trần, bậc và biên chunk | [movement_suite.gd](../tests/movement_suite.gd) | `_course` và `run` kiểm tra đường đi theo từng nhịp vật lý |
| Xoay và thu phóng | [iso_camera.gd](../scripts/rendering/iso_camera.gd) | `_input`, `_unhandled_input`, `RETURN_SECONDS`, `reset_pitch`, `_advance_pitch`, `set_radius`, `track` |
| Sửa hai trang cài đặt | [settings_panel.gd](../scenes/ui/settings_panel.gd) | `_build_video`, `_build_controls` |
| Đổi giới hạn tầm render và độ nhạy | [settings.gd](../scripts/core/settings.gd) | Hằng số đầu file, `_valid`, `_section` |
| Kiểm tra chuột, cấu hình và đổi số vùng | [camera_suite.gd](../tests/camera_suite.gd) | `run` gửi sự kiện qua Viewport |
| HUD và thanh chọn | [world_hud.gd](../scenes/ui/world_hud.gd) | `_draw`, `_gui_input` |
| Lắp các module vào cảnh | [valley.gd](../scenes/world/valley.gd) | `_ready`, `_window_changed` |

## Ví dụ thêm gạch nung vào phím 8

Từ 0.3.3, khối mặc định khóa đập. Chỉ đặt `breakable = true` sau dòng `super(...)` trong lớp của từng khối muốn mở. Cờ áp dụng cả loại tự nhiên và loại đã đặt.

Tạo `scripts/voxel/blocks/gach_nung.gd`. Dùng một ID chưa sử dụng từ 1 đến 255 và một phím còn trống từ 1 đến 9. Số 0 dành cho không khí. Không tái sử dụng ID của vật liệu đã phát hành.

```gdscript
extends "res://scripts/voxel/blocks/khoi.gd"
const ID := 14

func _init():
    # Tên tiếng Việt, màu cơ bản và phím trên thanh công cụ.
    super("Gạch nung", "c26243", 8)

func face_color(normal: Vector3i) -> Color:
    # Mặt trên bắt nắng hơn. Các mặt còn lại dùng hàm có sẵn của lớp cha.
    if normal.y > 0:
        return tint.lightened(0.12)
    return super.face_color(normal)
```

Thêm dòng `preload("res://scripts/voxel/blocks/gach_nung.gd"),` vào mảng `TYPES` trong `danh_muc.gd`. Chạy lại F5. Thanh vật liệu tự đọc tên, màu và phím. Bộ lưu tra ID qua cùng danh mục. Nếu muốn gạch xuất hiện trong thế giới mới, thêm quy tắc vào bộ sinh địa hình. Khi thay đổi số ô công cụ, cập nhật kỳ vọng số phím của bài kiểm tra `tests/world_suite.gd`.

## Một cú nhấp đi qua những đâu?

1. `BlockTool` lấy vị trí chuột và bắn tia vào collider địa hình. Lùi một chút theo pháp tuyến để lấy ô đặc. Khi đặt, tiến sang ô kề mặt đó.
2. `World.edit` kiểm tra giới hạn, ID, trạng thái tệp và quy tắc của loại khối. `Chunk.change` so sánh ID mới với nền sinh theo seed. Đào đất tạo thay đổi ID 0. Khôi phục đúng loại ban đầu xóa chênh lệch.
3. `Store.write` ghi tệp tạm và đổi tên khi xong. Nếu thất bại, phục hồi ID trước thao tác và báo lỗi.
4. Sau khi lưu thành công, tín hiệu `changed` yêu cầu vẽ lại chunk vừa sửa và các chunk chung mặt nếu ở biên. Hình hiển thị và va chạm dùng cùng tam giác.

## Thử lỗi thường gặp

- Mất khối khi qua biên. Nhấn G để xem lưới rộng, nhấn F3 để xem số chunk. Đặt ở X=527 rồi X=528, đi xa cho vùng cũ được dỡ và trở lại. Xem `affected` và `luoi_chunk.gd` nếu còn khe hở.
- Không đặt được. Kiểm tra ô đang có vật liệu, vị trí người chơi, biên thế giới, lớp đáy hoặc tệp chunk bị khóa.
- Đổi mã nhưng chưa thấy. Mở đúng project.godot và chạy F5. Tệp EXE đã xuất giữ nguyên mã ở thời điểm đóng gói.
- Muốn thử một địa hình khác. Đổi seed hoặc tăng `terrain_version` khi đổi thuật toán sinh. Bản lưu cũ được giữ ở thư mục tương ứng. Giai đoạn này chưa có di chuyển dữ liệu giữa hai phiên bản địa hình.
