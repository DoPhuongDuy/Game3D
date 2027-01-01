# Nhân vật và dân làng

Trong bản 0.3.1, hồ sơ lưu ngoại hình và ID trang bị. Người chơi có chỉ số, hoạt ảnh và điều khiển riêng. Xem [nhân vật và camera](GIAI-DOAN-3.md) để tìm các lớp và bài kiểm tra.

## Đề xuất cho giai đoạn NPC

| Mẫu NPC | Công việc | Sáng / ngày / tối | Liên kết |
|---|---|---|---|
| npc.smith | Thợ rèn | Nhà / lò / sân làng | Sửa công cụ khi được giúp tìm quặng |
| npc.keeper | Thủ thư | Chợ / thư viện / nhà | Đọc dấu khắc cửa hầm |
| npc.scout | Người dẫn đường | Bến / rừng / quán | Mở đường đến cửa phụ |

Định nghĩa có personality, occupation, schedule_id, dialogue_id và quest_ids. Thể hiện lưu home_id, vị trí, trạng thái AI, friendship, trust và reputation. Chỉ cập nhật lịch giản lược khi NPC ở xa.

Thứ tự thử từng bước là xuất hiện, di chuyển, máy trạng thái, lịch, nhà, hội thoại, quan hệ, nhiệm vụ rồi tải lại. Kiểm tra nhà bị phá trong khi NPC đi làm, NPC phải quay về điểm dự phòng và không còn nhận nhà cũ.
