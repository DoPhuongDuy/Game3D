# Bến Thông · Game3D v0.4.1 · Xây dựng và nhà ở

Mở `build/Ben-Thong-0.4.1.exe` trên Windows x64 hoặc mở `project.godot` trong Godot 4.5.1 Standard và nhấn F5. Chọn **Vào thế giới** rồi nhấn **B** để xây. Xem [hướng dẫn xây nhà, luồng code và tệp lưu](docs/GIAI-DOAN-4.md).

Chọn **Sáng tạo** để thử miễn phí. Khi dùng lại thế giới cũ, bản này đọc cùng thư mục lưu. Tránh mở lại bằng bản 0.3.3 sau khi xây vì bản cũ có thể bỏ dữ liệu vật thể khi ghi kho.

## Đục gỗ trong 0.4.1

Cầm gỗ hoặc ván (mặc định phím **5** hoặc **6** ngoài chế độ xây). Nhấn **K** để trang bị đục tay trái và mở xưởng. Nếu đang cầm món khác ở tay trái, kho cần chỗ cất món đó. Dùng bản 0.4.1 sau khi nhận đục vì các bản trước chưa biết mã vật phẩm mới.

![Bàn đục với hình năm bậc và va chạm hai bậc](docs/xuong-duc.png)

- Chọn **Hai bậc**, **Năm bậc**, **Ghế** hoặc **Khối đặc**. Khối đặc giữ kiểu va chạm đang chọn. Đổi kiểu ở góc dưới bên trái sẽ giữ nguyên hình.
- Chuột trái đục từng ô hoặc kéo một nét, chuột phải bù một ô sát mặt, **Z** hoàn tác. Xoay bằng **Q/E**, nghiêng bằng **W/S**, lăn chuột để thu phóng.
- Nhấn **Xem trước**, xoay bằng **F**, nhấn trái để đặt. **Esc** bỏ phôi. Đổi mẫu trên thanh xây cũng bỏ bản nháp. Chỉ vật đã đặt được lưu cùng thế giới. Trong Sinh tồn, mỗi vật tốn một khối và tháo bằng chuột phải trong chế độ **B** sẽ trả lại đúng loại.
- Để kiểm tra code, xem `scenes/ui/carving_panel.gd` nhận tia chuột, `scripts/building/carving.gd` lưu 512 byte và `carving_mesh.gd` ghép mặt. `builder.gd` đưa phôi đến `placement.gd` để ghi vào phần building trong inventory.cfg. `furniture.gd` tạo hai hộp cho thang, `scripts/player/player.gd` thử bước cao nửa ô trước khi thử nguyên ô.

## Thử nhanh

1. Bắt đầu ở góc gần trên cầu. Bấm chuột phải vào đèn cầu để bật hoặc tắt. Trong chế độ xây, phím F xoay mẫu.
2. Nhấn G để xem toàn cảnh, nhấn lần nữa để về mức zoom gần vừa dùng. Nhân vật chạy sẵn, giữ Shift để đi bộ, Space để nhảy. Thử đi dưới tán cây để thấy bóng nhân vật khi bị che.
3. Nhấn I, kéo vũ khí lên thanh công cụ rồi đóng kho. Đứng trên cầu, nhấn T rồi bấm chuột trái hoặc X. Chọn vũ khí khác bằng phím số và thử lại. T cất bia.
4. Thu thập gỗ, đá, đất và cỏ bằng tay hoặc cuốc. Trong chế độ xây, chuột phải tháo vật thể hoặc block đã xây từ bản 0.4.0 và hoàn vật liệu đã dùng.
5. Nhấn F3 để xem FPS, số khối, số mặt ghép và số chunk trong RAM. F8 trong bảng chẩn đoán tạo lỗi mẫu để thử GameLog.

| Phím | Thao tác |
|---|---|
| WASD, Shift, Space | Chạy theo camera, giữ Shift để đi bộ, nhảy. Chạy không tốn thể lực |
| B, Tab, 1–8 | Bật hoặc tắt xây, đổi trang và chọn mẫu trong trang |
| F, M khi xây | Xoay 90°, chọn vật đang trỏ để dời. Chuột trái xác nhận, chuột phải hủy dời |
| Chuột trái, phải khi xây | Đặt, tháo. Esc hủy dời hoặc thoát xây |
| I | Mở kho và tạm dừng. I hoặc Esc để đóng |
| V | Đổi đồ giữa tay chính và tay trái |
| T | Bật hoặc tắt ba bia tập cách chỗ đứng ban đầu 1, 2 và 3 block |
| X | Dùng động tác của tay chính theo hướng đang nhìn. Cầm kiếm và bấm tiếp lúc thu tay để nối combo |
| C | Bổ mạnh khi cầm kiếm |
| G, Ctrl + lăn chuột | Chuyển góc rộng và gần, thu phóng. Lăn thường đổi mẫu hoặc ô nhanh |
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

Ngoại hình và 8 ô đồ được lưu trong `%APPDATA%\Game3D\Preview\appearance.cfg`. Máu và thể lực bắt đầu đầy mỗi lần vào thế giới. Thế giới cao 32 block. Vị trí người chơi và trạng thái đèn cầu đặt lại mỗi lần vào thế giới. Các cửa, đèn và lò do người chơi đặt giữ trạng thái riêng trong `inventory.cfg`.

## Kiểm thử và xuất bản

Chạy ở thư mục chứa project.godot với Godot trong PATH. Lệnh cuối cần mẫu xuất Windows đúng phiên bản và thư mục build.

```powershell
godot --headless --path . -- --test
godot --path . -- --test --capture
godot --headless --path . --export-release "Windows Desktop" build/Ben-Thong-0.4.1.exe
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

Mã nguồn và cảnh minh họa nằm trong dự án. Các mô tả gameplay từ giai đoạn 5 trở đi là định hướng thiết kế.

Game dùng [Godot Engine](https://godotengine.org/license/) theo giấy phép MIT. [Thông tin bản quyền thành phần đi kèm](https://github.com/godotengine/godot/blob/4.5.1-stable/COPYRIGHT.txt).
