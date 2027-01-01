# Bến Thông · Game3D v0.3.3 · Giai đoạn 3

Mở `Ben-Thong-0.3.3.exe` trên Windows x64 hoặc mở `Game3D/project.godot` trong Godot 4.5.1 Standard và nhấn F5. Chọn **Ngoại hình** để thử mẫu 3D, đổi tóc, râu, màu da và màu vải. Chuyển qua **Trang bị** để thử từng món. Bấm **Lưu nhân vật**, sau đó **Vào thế giới**. Bản này tiếp tục thế giới Bến Thông 0.2.3 và đọc cùng thư mục lưu block.

## Thử nhanh

1. Bắt đầu ở góc gần trên cầu. Nhấn F để bật đèn có dấu thoi vàng. Đi sang đầu cầu còn lại và thử tắt đèn thứ hai. Nếu bạn đã đào mất cọc, xem [cách khôi phục đèn](docs/GIAI-DOAN-3.md).
2. Nhấn G để xem toàn cảnh, nhấn lần nữa để về mức zoom gần vừa dùng. Nhân vật chạy sẵn, giữ Shift để đi bộ, Space để nhảy. Thử đi dưới tán cây để thấy bóng nhân vật khi bị che.
3. Nhấn I, kéo vũ khí lên thanh công cụ rồi đóng kho. Đứng trên cầu, nhấn T rồi bấm chuột trái hoặc X. Chọn vũ khí khác bằng phím số và thử lại. T cất bia.
4. Toàn bộ block đang khóa đập, kể cả khối bạn vừa đặt. Để mở riêng đá, sửa `breakable = false` thành `breakable = true` tại [da.gd](scripts/voxel/blocks/da.gd) rồi chạy lại bằng F5. Muốn áp dụng cho EXE phải xuất lại game.
5. Nhấn F3 để xem FPS, số khối, số mặt ghép và số chunk trong RAM. F8 trong bảng chẩn đoán tạo lỗi mẫu để thử GameLog.

| Phím | Thao tác |
|---|---|
| WASD, Shift, Space | Chạy theo camera, giữ Shift để đi bộ, nhảy. Chạy không tốn thể lực |
| F | Bật hoặc tắt đèn gần nhất khi có gợi ý |
| I | Mở kho và tạm dừng. I hoặc Esc để đóng |
| V | Đổi đồ giữa tay chính và tay trái |
| T | Bật hoặc tắt ba bia tập cách chỗ đứng ban đầu 1, 2 và 3 block |
| X | Dùng động tác của tay chính theo hướng đang nhìn. Cầm kiếm và bấm tiếp lúc thu tay để nối combo |
| C | Bổ mạnh khi cầm kiếm |
| G, lăn chuột | Chuyển góc rộng và gần, thu phóng |
| Q, E | Xoay camera 90 độ |
| Ctrl + kéo chuột trái | Xoay ngang và nghiêng lên xuống. Nhả chuột hoặc Ctrl để dừng |
| R hoặc nút Góc chéo | Trở về góc chéo trong 0,42 giây, giữ nguyên hướng xoay ngang và mức zoom |
| 1–9 hoặc nhấp thanh công cụ | Chọn ô cầm ở tay chính |
| Chuột trái | Tấn công hoặc phá theo hướng trỏ. Giữ để đánh, đào liên tục. Cuốc phá khối đã mở quyền trong một nhát, tay không cần 3 cú, vũ khí chỉ chém |
| Chuột phải | Dùng vật đang trỏ như đèn cầu. Cầm giáp hay trang sức thì mặc vào. Cầm khối thì đặt, tay chính cầm đồ thì đặt khối ở tay trái. Giữ để đặt liên tục |
| Esc | Tạm dừng, tiếp tục hoặc đóng bảng cài đặt |
| F3 | Bảng chẩn đoán |

## Kho đồ và dụng cụ

Mọi thứ đều là vật phẩm như Minecraft: khối, cuốc, vũ khí, giáp và trang sức. Kho gồm thanh công cụ 9 ô, 27 ô chứa và các ô đeo trên người: đầu, thân, tay trái, cổ, tai, cổ tay, ngón tay. Món ở ô đang chọn trên thanh công cụ là tay chính. Tay trái nhận mọi thứ, khiên ở tay trái cộng giáp, còn vũ khí ở tay trái chỉ để mang.

Trong kho (phím I), kéo thả để chuyển, gộp hoặc tráo: chuột trái kéo cả chồng, chuột phải kéo một vật. Thả ra ngoài thì vật nằm yên chỗ cũ. Shift + bấm để mặc nhanh, tháo nhanh hoặc chuyển giữa thanh và ô chứa. Trỏ vào một món rồi nhấn phím số để đưa nó lên ô đó của thanh công cụ. Khối chồng tới 64, đồ mỗi ô một món.

Kho lưu theo thế giới. Lần đầu vào thế giới, đồ đang mặc trong màn Nhân vật được đưa lên người và đồ dự trữ vào kho. Bản lưu kho cũ được tự chuyển sang dạng mới. Đổi đồ trong game thì màn Nhân vật ở Home cũng đổi theo. Xem [hướng dẫn sửa và mở rộng code](docs/KHO-DO-VA-VU-KHI.md).

## Đi qua địa hình

Nhân vật đứng cao 2 block tính cả mũ. Giữ phím di chuyển để tự bước lên một block khi có đủ chỗ trên đầu. Tường cao hai block hoặc lối chỉ còn một block sẽ chặn đường. Có thể nhả phím rồi lùi ra. Khi đang về góc chéo, giữ Ctrl và kéo chuột trái để xoay tiếp từ góc hiện tại.

## Esc → Cài đặt

- **Điều khiển** cho chỉnh độ nhạy từ 25% đến 200%, đảo chiều dọc và trở về góc chéo bằng nút **Về góc chéo**. Hướng xoay ngang và mức zoom được giữ nguyên.
- **Đồ họa** cho chỉnh FPS, bóng đổ và tầm render bằng hai nút − và +. Mỗi cạnh có 3, 5, 7, 9, 11 hoặc 13 vùng. Mỗi vùng rộng 16 × 16 block, gồm hai chunk xếp chồng. Ví dụ 7 × 7 có tối đa 49 vùng và 98 chunk.
- Thiết lập tự lưu trong `%APPDATA%\Game3D\Preview\settings.cfg`. Khi tiếp tục, vùng xa được nạp dần từng vành. Nếu máy chậm, hạ tầm render. Nhấn G để xem gần mà vẫn giữ vùng đang nạp.

## Sửa mã và lưu dữ liệu

Xem **[nhân vật, camera và tương tác](docs/GIAI-DOAN-3.md)** hoặc [hướng dẫn thêm block](docs/GIAI-DOAN-2.md). Dữ liệu lưu trong `%APPDATA%\Game3D\Preview\worlds\pine_v1_3508\`. Tệp .vxc chứa phần thay đổi của một chunk. Tệp inventory.cfg lưu các ô vật liệu. Đường dẫn phụ thuộc phiên bản địa hình và seed. Hãy sao lưu cả thư mục nếu chuyển máy.

Ngoại hình và 8 ô đồ được lưu trong `%APPDATA%\Game3D\Preview\appearance.cfg`. Máu và thể lực bắt đầu đầy mỗi lần vào thế giới. Thế giới cao 32 block. Vị trí người chơi và trạng thái đèn được đặt lại mỗi lần vào thế giới. Hệ thống nhà, chế tạo và NPC thuộc các giai đoạn sau.

## Kiểm thử và xuất bản

Chạy ở thư mục chứa project.godot với Godot trong PATH. Lệnh cuối cần mẫu xuất Windows đúng phiên bản và thư mục outputs ở cấp cha.

```powershell
godot --headless --path . -- --test
godot --path . -- --test --capture
godot --headless --path . --export-release "Windows Desktop" ../outputs/Ben-Thong-0.3.3.exe
```

Chạy EXE với tham số `-- --test --capture` để kiểm tra cả bản đóng gói. Bộ thử dùng dữ liệu riêng, có hai log lỗi cố ý từ cảnh không tồn tại và F8. Kiểm tra dòng cuối có FAILURES=0 và không có lỗi GDScript.

## Tài liệu

- [Thiết kế gameplay](docs/GAME_DESIGN_DOCUMENT.md)
- [Kiến trúc và API](docs/TECHNICAL_ARCHITECTURE.md)
- [Thế giới](docs/WORLD_SPECIFICATION.md)
- [Nhân vật và NPC](docs/CHARACTER_NPC_SPECIFICATION.md)
- [Nhà và dungeon](docs/BUILDING_DUNGEON_SPECIFICATION.md)
- [Chiến đấu, nhiệm vụ và truyện](docs/COMBAT_QUEST_STORY_SPECIFICATION.md)
- [Các mốc và quy tắc Git](docs/DEVELOPMENT_ROADMAP.md)

Mã nguồn và cảnh minh họa nằm trong dự án. Các mô tả gameplay từ giai đoạn 4 trở đi là định hướng thiết kế.

Game dùng [Godot Engine](https://godotengine.org/license/) theo giấy phép MIT. [Thông tin bản quyền thành phần đi kèm](https://github.com/godotengine/godot/blob/4.5.1-stable/COPYRIGHT.txt).
