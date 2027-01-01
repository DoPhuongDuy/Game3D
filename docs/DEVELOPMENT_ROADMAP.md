# Lộ trình và nghiệm thu

## Giai đoạn 1 · Game Core
Mỗi dòng là một mốc có phạm vi tệp, giao diện và phép thử riêng. Chạy lại toàn bộ tests sau mỗi lần tích hợp. Kiểm tra thao tác trực tiếp trước khi phát hành.

| Mốc | Tệp phụ trách và hợp đồng | Kiểm tra tự động | Thử trong game |
|---|---|---|---|
| 01A | project.godot, scripts/core/event_bus, game_log, settings. Đầu vào cấu hình và thông điệp, đầu ra tín hiệu, log và tệp cấu hình | Kiểu dữ liệu, giới hạn, đọc lại và log | Đổi FPS, mở lại, F3 kiểm tra |
| 01B | data, scripts/core/registry. Catalog → bản sao bản ghi hoặc Resource | ID, trùng, tham chiếu sai, bản sao, phiên bản | Mở được cảnh theo ID |
| 01C | scripts/core/game_manager, scenes/main. ID → cảnh và trạng thái | Chuyển sai giữ cảnh cũ, tạm dừng dừng đồng hồ, vào lại | Vào thử, Esc, tiếp tục, quay về |
| 01D | scenes/ui, scenes/world, tests, export_presets.cfg. Phím và nút → API của Core | Kiểm tra nút UI, log lỗi mẫu và chạy lại chuỗi trên bản build | So sánh bóng, kiểm tra bảng F3, thoát |

## Giai đoạn 2 · World & Voxel

- 02A. Đọc ID bằng danh mục các lớp block, kiểm tra tọa độ thế giới và chunk.
- 02B. Sinh theo seed, ghép mặt, kiểm tra va chạm, vùng tải và dỡ.
- 02C. Chọn mặt bằng chuột, đặt và đào, ghi tệp riêng, khóa chunk khi tệp hỏng.
- 02D. Kiểm tra lại Game Core và các bài trong [world_suite.gd](../tests/world_suite.gd) trên bản Windows.

## Giai đoạn 3 · Nhân vật và camera

- 03A. Tách đọc phím, trọng lực, hỗ trợ nhảy và hoạt ảnh di chuyển. Kiểm tra va chạm, đi chéo, bước bậc, bơi và nhảy.
- 03B. Tách chọn vật tương tác và hành động của từng đối tượng. Kiểm tra hai đèn trên cầu, vật cản, giới hạn khoảng cách, dỡ chunk và tạm dừng.
- 03C. Bám nhân vật ở góc gần, ghi nhớ mức zoom khi xem toàn cảnh, làm nổi nhân vật bị che và đánh dấu vị trí tiếp đất.
- 03D. Tách máu, thể lực, công, giáp và trạng thái. Kiểm tra hồi sức, mất máu khi rơi, hồi sinh, đứng yên và vung vũ khí.
- 03E. Chọn ngoại hình ở Home, mặc đồ vào 8 ô riêng, lưu và tải lại. Kiểm tra cùng mô hình khi vào game. Xem [hướng dẫn nghiệm thu](GIAI-DOAN-3.md).

## Các giai đoạn tiếp theo

| Giai đoạn | Tiêu chí mở đường sang bước kế |
|---|---|
| 04 Building | Dựng nhà, kiểm tra kín và phá tường làm mất hiệu lực |
| 05 Inventory & Crafting | Chế tạo, trang bị và chuyển kho bảo toàn số lượng |
| 06 NPC | Nhận nhà, đi làm và về đúng giờ |
| 07 Dialogue & Quest | Hội thoại phản ánh nhiệm vụ và quan hệ |
| 08 Combat | Đánh, né và nhận vật phẩm đúng một lần |
| 09 Dungeon | Vào hầm, qua phòng, hạ boss và thoát được |
| 10 Progression | Tăng cấp và thay trang bị cho đúng chỉ số |
| 11 Story | Lựa chọn thay đổi thế giới và lời thoại |
| 12 Simulation | Phe phái, buôn bán, thời tiết và lịch nhất quán |
| 13 Persistence | Tải save cũ, giữ nhà, NPC, block đục, boss và lựa chọn |
| 14 Polish | Đo RAM, FPS và thời gian tải trên máy mục tiêu, thử trọn vòng chơi |

## Git
Nhánh main giữ mốc chạy được. Dùng nhánh feat/02-chunks cho ví dụ tính năng mới, fix/... cho bản sửa. Mỗi thay đổi chỉ nên phục vụ một mốc. Chạy test và xem git diff --check trước khi gộp. Gắn thẻ v0.x.y cho mốc đã kiểm tra. Theo dõi tệp .uid, bỏ qua cache .godot, tệp cá nhân và bản xuất. Không đổi ID đã phát hành nếu chưa có migration.
