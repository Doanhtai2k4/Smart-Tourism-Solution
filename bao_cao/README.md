# BỐ CỤC TỔNG THỂ BÁO CÁO ĐỒ ÁN TREKKO

**Tên đề tài:** Nghiên cứu và phát triển ứng dụng đa nền tảng hỗ trợ lập kế hoạch du lịch dựa trên AI tạo sinh và hệ thống gợi ý cá nhân hóa.

## MỞ ĐẦU

1. Lý do chọn đề tài
2. Mục tiêu của đề tài
   - Mục tiêu tổng quát
   - Mục tiêu cụ thể
3. Đối tượng và phạm vi nghiên cứu
   - Đối tượng nghiên cứu
   - Phạm vi chức năng
   - Phạm vi công nghệ và dữ liệu
4. Phương pháp nghiên cứu và phát triển
5. Ý nghĩa khoa học và thực tiễn của đề tài
6. Kết quả dự kiến và đóng góp của đề tài
7. Bố cục báo cáo

## CHƯƠNG 1. CƠ SỞ LÝ THUYẾT VÀ CÔNG NGHỆ

### 1.1. Tổng quan về các công nghệ phát triển hệ thống

#### 1.1.1. Flutter và ngôn ngữ Dart

#### 1.1.2. Quản lý trạng thái bằng Riverpod

#### 1.1.3. Điều hướng ứng dụng bằng GoRouter

#### 1.1.4. FastAPI và kiến trúc RESTful API

#### 1.1.5. Kiểm tra dữ liệu với Pydantic

#### 1.1.6. Firebase Authentication, Cloud Firestore và Firebase Storage

### 1.2. Cơ sở lý thuyết về trí tuệ nhân tạo

#### 1.2.1. Tổng quan về hệ thống gợi ý

#### 1.2.2. Mô hình gợi ý Two-Tower

#### 1.2.3. Xử lý ngôn ngữ tự nhiên và mô hình ngôn ngữ lớn

#### 1.2.4. Kỹ thuật Retrieval-Augmented Generation và Prompt Engineering

#### 1.2.5. Thuật toán phân cụm K-Means

#### 1.2.6. Phương pháp giảm chiều dữ liệu PCA

### 1.3. Các dịch vụ và công cụ hỗ trợ phát triển

#### 1.3.1. Groq API và mô hình ngôn ngữ Llama

#### 1.3.2. Dịch vụ bản đồ và định vị

#### 1.3.3. Dịch vụ thời tiết, hình ảnh và dữ liệu địa điểm

#### 1.3.4. TensorFlow và TensorFlow Recommenders

#### 1.3.5. Công cụ xử lý và phân tích dữ liệu

#### 1.3.6. Git, GitHub và quản lý mã nguồn

#### 1.3.7. Render, Firebase Hosting và công cụ triển khai

### 1.4. Tổng kết chương 1

## CHƯƠNG 2. PHÂN TÍCH VÀ THIẾT KẾ HỆ THỐNG

### 2.1. Phân tích yêu cầu hệ thống

#### 2.1.1. Mô tả bài toán

#### 2.1.2. Yêu cầu chức năng

#### 2.1.3. Yêu cầu phi chức năng

#### 2.1.4. Danh sách tác nhân

#### 2.1.5. Các quy tắc nghiệp vụ chính

### 2.2. Kiến trúc hệ thống

#### 2.2.1. Kiến trúc tổng thể

#### 2.2.2. Kiến trúc ứng dụng Flutter

#### 2.2.3. Kiến trúc dịch vụ FastAPI

#### 2.2.4. Kiến trúc dữ liệu và các dịch vụ đám mây

#### 2.2.5. Luồng giao tiếp giữa các thành phần

### 2.3. Thiết kế dữ liệu và bảo mật

#### 2.3.1. Mô hình dữ liệu Cloud Firestore

#### 2.3.2. Mô tả các collection và trường dữ liệu chính

#### 2.3.3. Quan hệ giữa người dùng, chuyến đi và điểm đến

#### 2.3.4. Thiết kế Firebase Security Rules

#### 2.3.5. Bảo vệ khóa dịch vụ và dữ liệu nhạy cảm

### 2.4. Biểu đồ Use Case

#### 2.4.1. Biểu đồ Use Case tổng quát

#### 2.4.2. Use Case xác thực và thiết lập ban đầu

#### 2.4.3. Use Case khám phá và gợi ý địa điểm

#### 2.4.4. Use Case lập kế hoạch và quản lý chuyến đi

#### 2.4.5. Use Case cộng tác và giao tiếp

#### 2.4.6. Use Case tiện ích hỗ trợ chuyến đi

#### 2.4.7. Use Case quản trị hệ thống

### 2.5. Biểu đồ hoạt động

#### 2.5.1. Quy trình xác thực và thiết lập ban đầu

#### 2.5.2. Quy trình khám phá và nhận gợi ý cá nhân hóa

#### 2.5.3. Quy trình lập kế hoạch chuyến đi bằng AI

#### 2.5.4. Quy trình điều chỉnh lịch trình

#### 2.5.5. Quy trình cộng tác và trò chuyện nhóm

#### 2.5.6. Quy trình quản lý chi tiêu, hành lý và tài liệu

#### 2.5.7. Quy trình quản trị hệ thống

### 2.6. Biểu đồ lớp

#### 2.6.1. Biểu đồ lớp tổng quát

#### 2.6.2. Nhóm lớp người dùng và xác thực

#### 2.6.3. Nhóm lớp điểm đến và gợi ý

#### 2.6.4. Nhóm lớp chuyến đi và lịch trình

#### 2.6.5. Nhóm lớp cộng tác và tiện ích

#### 2.6.6. Nhóm lớp dịch vụ và dữ liệu

### 2.7. Biểu đồ tuần tự

#### 2.7.1. Tuần tự xác thực và thiết lập ban đầu

#### 2.7.2. Tuần tự gợi ý địa điểm cá nhân hóa

#### 2.7.3. Tuần tự lập kế hoạch chuyến đi bằng AI

#### 2.7.4. Tuần tự điều chỉnh lịch trình

#### 2.7.5. Tuần tự cộng tác và giao tiếp

#### 2.7.6. Tuần tự quản lý tiện ích chuyến đi

#### 2.7.7. Tuần tự quản trị hệ thống

### 2.8. Thiết kế giao diện

#### 2.8.1. Nguyên tắc thiết kế giao diện

#### 2.8.2. Sơ đồ điều hướng ứng dụng

#### 2.8.3. Thiết kế giao diện người dùng

#### 2.8.4. Thiết kế giao diện quản trị

### 2.9. Tổng kết chương 2

## CHƯƠNG 3. TRIỂN KHAI XÂY DỰNG HỆ THỐNG

### 3.1. Môi trường và cấu hình phát triển

#### 3.1.1. Môi trường phát triển Flutter

#### 3.1.2. Môi trường phát triển Python và FastAPI

#### 3.1.3. Cấu hình Firebase và dịch vụ bên thứ ba

#### 3.1.4. Tổ chức và quản lý mã nguồn

### 3.2. Xây dựng ứng dụng Flutter dành cho người dùng

#### 3.2.1. Xác thực và thiết lập hồ sơ ban đầu

#### 3.2.2. Trang chủ và khám phá địa điểm

#### 3.2.3. Tìm kiếm và xem chi tiết địa điểm

#### 3.2.4. Gợi ý địa điểm cá nhân hóa

#### 3.2.5. Tạo lịch trình du lịch bằng AI

#### 3.2.6. Quản lý và theo dõi chuyến đi

#### 3.2.7. Điều chỉnh lịch trình theo tình huống

#### 3.2.8. Cộng tác nhóm và trò chuyện

#### 3.2.9. Trợ lý chatbot AI

#### 3.2.10. Quản lý chi tiêu, hành lý và tài liệu

#### 3.2.11. Lịch sử, thông báo và cài đặt

### 3.3. Xây dựng giao diện quản trị hệ thống

#### 3.3.1. Bảng điều khiển và thống kê

#### 3.3.2. Quản lý người dùng

#### 3.3.3. Quản lý điểm đến

#### 3.3.4. Quản lý chuyến đi

#### 3.3.5. Kiểm duyệt đánh giá và báo cáo

### 3.4. Xây dựng dịch vụ backend

#### 3.4.1. Khởi tạo và cấu hình FastAPI

#### 3.4.2. Xây dựng các API quản lý chuyến đi

#### 3.4.3. Xây dựng API chatbot và danh sách hành lý

#### 3.4.4. Tích hợp Firebase Admin SDK

#### 3.4.5. Kiểm tra dữ liệu và xử lý lỗi

#### 3.4.6. Ghi nhật ký và theo dõi trạng thái dịch vụ

### 3.5. Xây dựng các chức năng AI và học máy

#### 3.5.1. Thu thập và tiền xử lý dữ liệu

#### 3.5.2. Xây dựng mô hình gợi ý Two-Tower

#### 3.5.3. Xử lý người dùng mới bằng Cold Start

#### 3.5.4. Xây dựng bộ sinh lịch trình sử dụng RAG

#### 3.5.5. Xây dựng chatbot theo ngữ cảnh chuyến đi

#### 3.5.6. Phân cụm và phân tích hành vi người dùng

#### 3.5.7. Quy trình huấn luyện lại mô hình

### 3.6. Triển khai hệ thống

#### 3.6.1. Triển khai backend trên Render

#### 3.6.2. Triển khai Firebase Rules và chỉ mục Firestore

#### 3.6.3. Xây dựng ứng dụng Android

#### 3.6.4. Triển khai giao diện quản trị web

#### 3.6.5. Quản lý biến môi trường và khóa dịch vụ

### 3.7. Kiểm thử và đánh giá hệ thống

#### 3.7.1. Môi trường, dữ liệu và kịch bản kiểm thử

#### 3.7.2. Kiểm thử các chức năng dành cho người dùng

#### 3.7.3. Kiểm thử các chức năng quản trị

#### 3.7.4. Kiểm thử hiệu năng, độ ổn định và bảo mật

#### 3.7.5. Đánh giá mô hình gợi ý địa điểm

#### 3.7.6. Đánh giá lịch trình và chatbot do AI tạo ra

#### 3.7.7. Đánh giá kết quả phân cụm người dùng

#### 3.7.8. Kết quả kiểm thử tổng hợp và thảo luận

### 3.8. Tổng kết chương 3

## KẾT LUẬN VÀ HƯỚNG PHÁT TRIỂN

1. Kết quả đạt được
2. Đóng góp của đề tài
3. Những hạn chế còn tồn tại
4. Hướng phát triển trong tương lai

## TÀI LIỆU THAM KHẢO

Tài liệu tham khảo được trình bày thống nhất theo quy định của nhà trường, bao gồm sách, bài báo khoa học, tài liệu kỹ thuật và tài liệu chính thức của các công nghệ được sử dụng.

## PHỤ LỤC

### Phụ lục A. Danh sách API của hệ thống

### Phụ lục B. Cấu trúc dữ liệu Cloud Firestore

### Phụ lục C. Bảng kịch bản và kết quả kiểm thử

### Phụ lục D. Hình ảnh giao diện hệ thống

### Phụ lục E. Hướng dẫn cài đặt và triển khai
