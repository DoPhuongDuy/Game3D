# Nhà và dungeon · Đề xuất

Tường, sàn, mái dùng voxel. Cửa, giường, đèn và lò là object có điểm neo, hướng, vùng chiếm chỗ và ID. Xem trước vị trí rồi xác nhận một lần, hoàn vật liệu một lần khi phá. Kiểm tra sàn liên tục, tường bao, cửa ra vào, không gian trống và diện tích tối thiểu cấu hình được. Tính lại vùng bị ảnh hưởng khi sửa tường. Nhà hợp lệ phát mã nhà cho hệ thống cư trú.

Dungeon đầu dùng phòng thiết kế sẵn. Mỗi phòng khai báo room_id, cổng vào ra có hướng, vùng va chạm, điểm sinh và luật cho phép xây dựng. Tuyến chính đi từ cửa vào qua phòng chiến đấu và câu đố tới đấu trường rồi lối ra. Phòng bẫy dẫn đến rương phụ. Sau này ghép các phòng theo seed cho mỏ, hang hoặc tàn tích.

Kiểm tra đồ thị có đường đến boss, chìa khóa nằm trước cửa khóa, điểm sinh không nằm trong tường, cửa khớp khi xoay và phần thưởng không lặp sau tải lại.
