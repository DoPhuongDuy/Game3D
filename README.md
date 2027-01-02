# Bến Thông · Game3D v0.4.1 · Xây dựng và nhà ở

**Giai đoạn 5** · Nhấn **J** để chế tạo, **I** mở kho, **H** thả và **L** nhặt đồ. Xem [hướng dẫn rương, chế tạo và dữ liệu vật phẩm](docs/GIAI-DOAN-5.md).

Mở `project.godot` trong Godot 4.5.1 Standard và nhấn F5. Chọn **Năm lục địa** để khám phá 20 biome. Nhấn **P** để tra tọa độ và vị trí. Chọn **Bến Thông cũ** để mở lại thung lũng và kho cũ. Phím **B** chuyển thẳng sang góc nhìn thứ nhất. Xem [hướng dẫn xây nhà, luồng code và tệp lưu](docs/GIAI-DOAN-4.md).

Chọn **Sáng tạo** để thử miễn phí. Khi dùng lại thế giới cũ, bản này đọc cùng thư mục lưu. Tránh mở lại bằng bản 0.3.3 sau khi xây vì bản cũ có thể bỏ dữ liệu vật thể khi ghi kho.

## Năm lục địa

[Ảnh bản đồ](docs/nam-luc-dia.png) · [Điểm xuất phát](docs/diem-xuat-phat.png)

Thế giới rộng 10.240 × 10.240 block, mỗi ô lưới trên bản đồ rộng 1.280 block. Mực nước ở Y 5,75. Núi đá có thể đạt Y 26. Chọn tên biome để tô sáng các vùng tương ứng và xem một mốc gần bạn. Chuyển sang **5 lục địa** để xem tên và số từng vùng. Điểm xuất phát nằm trên lục địa số 3 tại X 5097, Z 5354. Nhấn **P** hoặc chọn **Bản đồ**, rê chuột để tra tọa độ, chọn tên vùng để định vị. Đóng bằng **P** hoặc **Esc**. Bản đồ thể hiện đường bờ ban đầu và vị trí người chơi khi mở. Các chỉnh sửa block và công trình do người chơi đặt chưa hiện trên bản đồ.

- `scripts/world/continents.gd` lưu tọa độ đường bờ và tên vùng. X tăng về đông, Z tăng về nam. Ba đảo tây bắc thuộc cùng một vùng.
- `continents.sample(x,z)` ghép khoảng cách đến bờ (`coast_distance.gd`), khí hậu (`biome_climate.gd`) và độ cao (`biome_relief.gd`). Kết quả gồm mã biome và chiều cao cột. `dia_hinh.gd` dùng `biome_ground.gd` để xếp block. Bản đồ P và HUD dùng cùng kết quả qua `biome_chart.gd` và `world_hud.gd`.
- Vành cát giữa hai lục địa có ốc đảo và savan bao quanh. Vùng nóng ẩm có rừng nhiệt đới và rừng ngập mặn. Về hai cực có rừng tuyết, lãnh nguyên và băng. Các vùng cây, hoa chỉ được đánh dấu. Chưa sinh thực vật.
- `scenes/world/valley.gd` tách kho, vật thể và thay đổi địa hình ở `user://worlds/continents_v3_<seed>`. Dữ liệu nền phẳng ở `continents_v2_<seed>` và `continents_v1_<seed>` không tự chuyển sang bản mới. Bến Thông cũ giữ thư mục `pine_v<version>_<seed>`. Khi đổi đường bờ sau này cần lưu ý chunk chỉ lưu phần khác với nền gốc.

- Để chỉ kiểm tra Năm lục địa, chạy Godot Debug với đối số người dùng `--test --flat-only`. Thêm `--capture` để chụp điểm xuất phát và bản đồ.

## Đục gỗ trong 0.4.1

Cầm gỗ hoặc ván và nhấn **K**. Xưởng tự trang bị đục tay trái. Nếu tay trái đang cầm món khác, kho cần chỗ cất món đó.

![Tám loại hình và va chạm](docs/mau-duc.png)

1. Chọn loại để xác định va chạm, sau đó chọn **Cơ bản**, **Trang trí** hoặc hình tự lưu. Cầu thang có hai bậc va chạm. Đục lỗ không thay đổi hộp va chạm.
2. Chuột trái đục, chuột phải bù ô, **Z** hoàn tác. Giữ chuột giữa hoặc **Alt/Ctrl + chuột trái** rồi kéo trong khung để xoay ngang và nghiêng tới mặt dưới. Thả nút để đục tiếp. Lăn chuột để thu phóng. Vẫn có thể dùng **Q/E** và **W/S**. Lưu trước khi bấm **Đổi hình** nếu muốn giữ bản nháp.
3. Nhập tên và nhấn **Lưu hình** để thêm phiên bản riêng trong nhóm đang chọn. **Xuất tệp** lưu bản sao JSON. Dùng **Nhập tệp** hoặc kéo thả một tệp JSON của xưởng vào màn chọn. Các thao tác này không tiêu hao vật liệu.
4. Dùng **−**, **+** hoặc **Tối đa** để chọn số món theo chồng gỗ hoặc ván trong tay chính. **Nhận đồ** trừ một khối mỗi món trong Sinh tồn. Sáng tạo giữ giới hạn số lượng nhưng không trừ khối. Nếu kho không chứa đủ cả đợt, game giữ nguyên kho và bản nháp.
5. Chọn thành phẩm trên thanh nhanh. Nếu thanh đầy, dùng **I** chuyển vật phẩm từ kho vào ô 1–9. Xoay bằng **F**, nhấp phải để đặt, nhấp trái để tháo. Đồ giống nhau về hình, màu, loại và vật liệu xếp chung tối đa 64 món mỗi ô.

![Chọn hình của kệ sách](docs/hinh-dang.png)

![Chọn số lượng trước khi nhận](docs/xuong-duc.png)

## Thử nhanh

1. Bắt đầu ở góc gần trên cầu. Bấm chuột phải vào đèn cầu để bật hoặc tắt. Cầm vật phẩm rồi nhấn F để xoay.
2. Nhấn G để xem toàn cảnh, nhấn lần nữa để về mức zoom gần vừa dùng. Nhân vật chạy sẵn, giữ Shift để đi bộ, Space để nhảy. Thử đi dưới tán cây để thấy bóng nhân vật khi bị che.
3. Nhấn I, kéo vũ khí lên thanh công cụ rồi đóng kho. Đứng trên cầu, nhấn T rồi bấm chuột trái hoặc X. Chọn vũ khí khác bằng phím số và thử lại. T cất bia.
4. Thu thập gỗ, đá, đất và cỏ bằng tay hoặc cuốc. Nhấp trái vào vật thể để tháo.
5. Nhấn F3 để xem FPS, số khối, số mặt ghép và số chunk trong RAM. F8 trong bảng chẩn đoán tạo lỗi mẫu để thử GameLog.

| Phím | Thao tác |
|---|---|
| WASD, Shift, Space | Chạy theo camera, giữ Shift để đi bộ, nhảy. Chạy không tốn thể lực |
| B, F5 | Chuyển sang góc nhìn thứ nhất, đổi qua lại hai góc nhìn |
| K | Mở thư viện mẫu đục khi cầm gỗ hoặc ván |
| F, M | Xoay 90°, chọn vật đang trỏ để dời. Chuột phải xác nhận, Esc hủy dời |
| Chuột trái, phải | Đào hoặc tháo, dùng hoặc đặt vật phẩm |
| I | Mở kho và tạm dừng. I hoặc Esc để đóng |
| V | Đổi đồ giữa tay chính và tay trái |
| T | Bật hoặc tắt ba bia tập cách chỗ đứng ban đầu 1, 2 và 3 block |
| X | Dùng động tác của tay chính theo hướng đang nhìn. Cầm kiếm và bấm tiếp lúc thu tay để nối combo |
| C | Bổ mạnh khi cầm kiếm |
| G, Ctrl + lăn chuột | Chuyển góc rộng và gần, thu phóng. Lăn thường đổi ô nhanh |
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
