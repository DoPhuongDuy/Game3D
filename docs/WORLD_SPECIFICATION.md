# Thế giới hữu hạn · Giai đoạn 2

Mặt bằng X,Z thuộc [0,1024). Y hướng lên. Chunk 16³, mỗi tầng có 64 × 64 chunk. Bản 0.2 thử nghiệm chiều cao 32 và 1 đơn vị Godot trên mỗi cạnh. Các giới hạn vật lý cuối cùng vẫn chưa chốt. Xem [hướng dẫn giai đoạn 2](GIAI-DOAN-2.md).

- Tọa độ chunk bằng floor(block / 16) trên từng trục. Vị trí cục bộ bằng block − chunk × 16. Ví dụ X bằng 15, 16, 1023 cho cặp (0,15), (1,0), (63,15). Từ chối −1 và 1024 trên X,Z.
- Sinh theo seed, chỉ duy trì vùng gần người chơi và vành đệm. Áp ngân sách tạo mesh mỗi frame, loại bỏ kết quả cũ sau khi chunk bị dỡ.
- Lưu block ID gọn trong mảng. Greedy meshing gộp mặt đồng chất. Đọc láng giềng ở biên, đánh dấu cả hai chunk khi sửa sát mép. Dùng cùng dữ liệu cho mesh và va chạm.
- Dự kiến ở giai đoạn sau, Chisel chỉ cấp phát cho block đã đục, thử resolution 16. Lưu độ phân giải và dữ liệu vi mô thay vì chỉ lưu mesh. Save theo seed và phần thay đổi từng chunk.
- Nghiệm thu giai đoạn 2 bằng cách đi qua đường nối, đặt và phá ở góc, tải lại các thay đổi và so số chunk đang hoạt động với diện tích vùng tải. Cửa sổ chuẩn gồm 9 cột × 2 tầng. Khi chuyển vùng, hàng đợi có thể tạm giữ thêm dữ liệu trong RAM cho tới khi thay xong cửa sổ.
