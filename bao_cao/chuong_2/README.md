# Chương 2. Phân tích và thiết kế hệ thống

Thư mục này là nguồn làm việc cho Chương 2 của báo cáo đồ án Trekko. Mỗi sơ đồ được lưu ở ba dạng:

- `drawio/`: file nguồn có thể mở và chỉnh sửa trên diagrams.net.
- `exports/svg/`: ảnh vector dùng để lưu trữ hoặc chỉnh sửa tiếp.
- `exports/png/`: ảnh độ phân giải cao dùng để chèn vào Google Docs hoặc Word.

## Cấu trúc nội dung dự kiến

1. `2.1_yeu_cau_he_thong`: yêu cầu chức năng, phi chức năng và tác nhân.
2. `2.2_kien_truc_he_thong`: kiến trúc tổng thể và mô tả các thành phần.
3. `2.3_du_lieu_va_bao_mat`: mô hình Firestore, phân quyền và Security Rules.
4. `2.4_use_case`: Use Case tổng quát và các Use Case chi tiết.
5. `2.5_activity`: các biểu đồ hoạt động của luồng nghiệp vụ chính.
6. `2.6_class`: biểu đồ lớp tổng quát và các nhóm lớp miền.
7. `2.7_sequence`: các biểu đồ tuần tự theo nhóm chức năng.
8. `2.8_thiet_ke_giao_dien`: nguyên tắc giao diện, sơ đồ điều hướng và thiết kế các màn hình chính.
9. `2.9_tong_ket`: tổng kết chương.

## Danh sách sơ đồ

| Mã | Sơ đồ | Trạng thái |
|---|---|---|
| Hình 2.1 | Kiến trúc tổng thể hệ thống Trekko | Đã tạo |
| Hình 2.2 | Use Case tổng quát | Đã tạo |
| Hình 2.3 | Cấu trúc dữ liệu Firestore | Chờ thực hiện |
| Hình 2.4 | Use Case xác thực và thiết lập ban đầu | Chờ thực hiện |
| Hình 2.5 | Use Case khám phá và tương tác điểm đến | Chờ thực hiện |
| Hình 2.6 | Use Case lập kế hoạch và quản lý chuyến đi | Chờ thực hiện |
| Hình 2.7 | Use Case cộng tác và giao tiếp | Chờ thực hiện |
| Hình 2.8 | Use Case quản trị hệ thống | Chờ thực hiện |
| Hình 2.9 | Activity xác thực và thiết lập ban đầu | Chờ thực hiện |
| Hình 2.10 | Activity lập kế hoạch chuyến đi bằng AI | Chờ thực hiện |
| Hình 2.11 | Activity cộng tác và giao tiếp | Chờ thực hiện |
| Hình 2.12 | Activity khám phá và tương tác | Chờ thực hiện |
| Hình 2.13 | Activity lịch sử và thông báo | Chờ thực hiện |
| Hình 2.14 | Activity quản trị hệ thống | Chờ thực hiện |
| Hình 2.15 | Class Diagram tổng quát | Chờ thực hiện |
| Hình 2.16 | Sequence xác thực và thiết lập ban đầu | Chờ thực hiện |
| Hình 2.17 | Sequence lập kế hoạch bằng AI | Chờ thực hiện |
| Hình 2.18 | Sequence cộng tác và giao tiếp | Chờ thực hiện |
| Hình 2.19 | Sequence khám phá và tương tác | Chờ thực hiện |
| Hình 2.20 | Sequence lịch sử và thông báo | Chờ thực hiện |
| Hình 2.21 | Sequence quản trị hệ thống | Chờ thực hiện |

Chạy `python tools/generate_diagrams.py` để tái tạo các file nguồn và ảnh xuất.
