// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appName => 'Trợ lý Du lịch AI';

  @override
  String get trip_review_title => 'Đánh giá địa điểm trong chuyến đi';

  @override
  String get trip_review_prompt =>
      'Đánh giá được duyệt sẽ hiển thị công khai và cập nhật điểm địa điểm.';

  @override
  String get trip_review_comment_hint =>
      'Nhận xét về chuyến đi (không bắt buộc)';

  @override
  String get trip_review_load_failed => 'Không tải được đánh giá chuyến đi.';

  @override
  String get trip_review_destination_not_found =>
      'Không tìm thấy địa điểm để gắn đánh giá.';

  @override
  String get trip_review_pending => 'Đánh giá đang chờ quản trị viên duyệt.';

  @override
  String get trip_review_approved =>
      'Đánh giá đã được duyệt và đang hiển thị công khai.';

  @override
  String get trip_review_rejected =>
      'Đánh giá bị từ chối, không ảnh hưởng đến điểm địa điểm.';

  @override
  String get trip_review_locked =>
      'Đánh giá đã bị quản trị viên khóa. Bạn không thể chỉnh sửa.';

  @override
  String get onboarding_title => 'Lên kế hoạch cùng Travel AI.';

  @override
  String get continue_with_email => 'Tiếp tục với Email';

  @override
  String get sign_in_title => 'Đăng nhập.';

  @override
  String get sign_in_subtitle => 'Vui lòng nhập đầy đủ thông tin để đăng nhập.';

  @override
  String get email_label => 'Email';

  @override
  String get email_hint => 'Nhập email';

  @override
  String get email_required => 'Vui lòng nhập email';

  @override
  String get email_invalid => 'Email không hợp lệ';

  @override
  String get password_label => 'Mật khẩu';

  @override
  String get password_hint => 'Nhập mật khẩu';

  @override
  String get password_invalid => 'Mật khẩu phải có ít nhất 6 ký tự';

  @override
  String get sign_in_button => 'Đăng nhập';

  @override
  String get no_account_signup => 'Chưa có tài khoản? Đăng ký ngay!';

  @override
  String get sign_up_title => 'Đăng ký.';

  @override
  String get sign_up_subtitle => 'Vui lòng nhập đầy đủ thông tin để đăng ký.';

  @override
  String get sign_up_button => 'Đăng ký';

  @override
  String get already_have_account => 'Đã có tài khoản? Đăng nhập!';

  @override
  String get cancel => 'Hủy';

  @override
  String get save => 'Lưu';

  @override
  String get delete => 'Xóa';

  @override
  String get edit => 'Chỉnh sửa';

  @override
  String get done => 'Xong';

  @override
  String get ok => 'OK';

  @override
  String get yes => 'Có';

  @override
  String get no => 'Không';

  @override
  String get loading => 'Đang tải...';

  @override
  String get error => 'Lỗi';

  @override
  String get retry => 'Thử lại';

  @override
  String get back => 'Quay lại';

  @override
  String get next => 'Tiếp theo';

  @override
  String get skip => 'Bỏ qua';

  @override
  String get signIn => 'Đăng nhập';

  @override
  String get signUp => 'Đăng ký';

  @override
  String get signOut => 'Đăng xuất';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mật khẩu';

  @override
  String get confirmPassword => 'Xác nhận mật khẩu';

  @override
  String get forgotPassword => 'Quên mật khẩu?';

  @override
  String get dontHaveAccount => 'Chưa có tài khoản?';

  @override
  String get alreadyHaveAccount => 'Đã có tài khoản?';

  @override
  String get signInWithGoogle => 'Đăng nhập với Google';

  @override
  String get history => 'Lịch sử';

  @override
  String get travelHistory => 'Lịch sử du lịch';

  @override
  String get filterBy => 'Lọc theo';

  @override
  String get favorite => 'Yêu thích';

  @override
  String get yourTrips => 'Chuyến đi của bạn';

  @override
  String get yourTravelHistory => 'Lịch sử chuyến đi';

  @override
  String get thisMonth => 'Tháng này';

  @override
  String get lastMonth => 'Tháng trước';

  @override
  String get previousMonth => 'Tháng trước đó';

  @override
  String get nextMonth => 'Tháng sau';

  @override
  String get selectMonth => 'Chọn tháng';

  @override
  String get noTripsYet => 'Chưa có chuyến đi nào';

  @override
  String get noTripsMessage => 'Lịch sử du lịch của bạn sẽ xuất hiện tại đây';

  @override
  String get days => 'ngày';

  @override
  String get duration => 'Thời gian';

  @override
  String get budget => 'Ngân sách';

  @override
  String get budgetType => 'Loại ngân sách';

  @override
  String get destination => 'Điểm đến';

  @override
  String get startDate => 'Ngày bắt đầu';

  @override
  String get endDate => 'Ngày kết thúc';

  @override
  String get tripType => 'Loại chuyến đi';

  @override
  String get adventure => 'Khám phá';

  @override
  String get leisure => 'Nghỉ dưỡng';

  @override
  String get business => 'Công tác';

  @override
  String get family => 'Gia đình';

  @override
  String get solo => 'Cá nhân';

  @override
  String get settings => 'Cài đặt';

  @override
  String get profile => 'Hồ sơ';

  @override
  String get user => 'Người dùng';

  @override
  String get preferences => 'Sở thích';

  @override
  String get account => 'Tài khoản';

  @override
  String get support => 'Hỗ trợ';

  @override
  String get actions => 'Hành động';

  @override
  String get themeMode => 'Chế độ giao diện';

  @override
  String get themeModeDescription => 'Chuyển đổi giữa chế độ sáng và tối';

  @override
  String get lightMode => 'Chế độ sáng';

  @override
  String get darkMode => 'Chế độ tối';

  @override
  String get systemDefault => 'Mặc định hệ thống';

  @override
  String get language => 'Ngôn ngữ';

  @override
  String get languageDescription => 'Chọn ngôn ngữ ưu tiên của bạn';

  @override
  String get selectLanguage => 'Chọn ngôn ngữ';

  @override
  String get editProfile => 'Sửa hồ sơ';

  @override
  String get fullName => 'Họ và tên';

  @override
  String get emailAddress => 'Địa chỉ Email';

  @override
  String get enterNameError => 'Vui lòng nhập tên của bạn';

  @override
  String get enterEmailError => 'Vui lòng nhập email';

  @override
  String get invalidEmailError => 'Vui lòng nhập email hợp lệ';

  @override
  String get saveChanges => 'Lưu thay đổi';

  @override
  String get profileUpdated => 'Cập nhật hồ sơ thành công';

  @override
  String get pleaseEnterName => 'Vui lòng nhập tên';

  @override
  String get pleaseEnterEmail => 'Vui lòng nhập email';

  @override
  String get pleaseEnterValidEmail => 'Vui lòng nhập email hợp lệ';

  @override
  String get pleaseEnterPhone => 'Vui lòng nhập số điện thoại';

  @override
  String get privacySecurity => 'Quyền riêng tư & Bảo mật';

  @override
  String get privacySecurityDescription => 'Quản lý cài đặt quyền riêng tư';

  @override
  String get notifications => 'Thông báo';

  @override
  String get notificationsDescription => 'Cấu hình tùy chọn thông báo';

  @override
  String get helpSupport => 'Trợ giúp & Hỗ trợ';

  @override
  String get helpSupportDescription => 'Nhận hỗ trợ về ứng dụng';

  @override
  String get about => 'Giới thiệu';

  @override
  String get aboutDescription => 'Phiên bản và thông tin ứng dụng';

  @override
  String get logOut => 'Đăng xuất';

  @override
  String get logOutDescription => 'Thoát khỏi tài khoản của bạn';

  @override
  String get logOutConfirmation => 'Bạn có chắc chắn muốn đăng xuất không?';

  @override
  String get logOutSuccess => 'Đăng xuất thành công';

  @override
  String get english => 'Tiếng Anh';

  @override
  String get hindi => 'Tiếng Hindi';

  @override
  String get somethingWentWrong => 'Đã có lỗi xảy ra';

  @override
  String get networkError => 'Lỗi mạng. Vui lòng kiểm tra kết nối';

  @override
  String get authenticationFailed => 'Xác thực thất bại';

  @override
  String get userNotFound => 'Không tìm thấy người dùng';

  @override
  String get invalidCredentials => 'Thông tin đăng nhập không hợp lệ';

  @override
  String get emailAlreadyInUse => 'Email đã được sử dụng';

  @override
  String get weakPassword => 'Mật khẩu quá yếu';

  @override
  String get tryAgain => 'Vui lòng thử lại';

  @override
  String get fieldRequired => 'Trường này là bắt buộc';

  @override
  String get invalidEmail => 'Email không hợp lệ';

  @override
  String get passwordTooShort => 'Mật khẩu phải có ít nhất 6 ký tự';

  @override
  String get passwordsDontMatch => 'Mật khẩu không khớp';

  @override
  String get invalidPhoneNumber => 'Số điện thoại không hợp lệ';

  @override
  String get home => 'Trang chủ';

  @override
  String get explore => 'Khám phá';

  @override
  String get trips => 'Chuyến đi';

  @override
  String get favorites => 'Yêu thích';

  @override
  String get overview => 'Tổng quan';

  @override
  String get tripOverview => 'Tổng quan chuyến đi';

  @override
  String get itinerary => 'Lịch trình';

  @override
  String get activities => 'Hoạt động';

  @override
  String get day => 'Ngày';

  @override
  String get morning => 'Buổi sáng';

  @override
  String get afternoon => 'Buổi chiều';

  @override
  String get evening => 'Buổi tối';

  @override
  String get night => 'Ban đêm';

  @override
  String get searchDestination => 'Tìm điểm đến...';

  @override
  String get enterDestination => 'Nhập điểm đến';

  @override
  String get selectDate => 'Chọn ngày';

  @override
  String get selectBudget => 'Chọn ngân sách';

  @override
  String get addNote => 'Thêm ghi chú...';

  @override
  String get or => 'hoặc';

  @override
  String get and => 'và';

  @override
  String get word_with => 'với';

  @override
  String get from => 'từ';

  @override
  String get to => 'đến';

  @override
  String get word_in => 'tại';

  @override
  String get at => 'lúc';

  @override
  String get on => 'vào';

  @override
  String get word_for => 'cho';

  @override
  String get view => 'Xem';

  @override
  String get details => 'Chi tiết';

  @override
  String get more => 'Thêm';

  @override
  String get less => 'Ẩn bớt';

  @override
  String get show => 'Hiện';

  @override
  String get hide => 'Ẩn';

  @override
  String get search => 'Tìm kiếm';

  @override
  String get filter => 'Lọc';

  @override
  String get sort => 'Sắp xếp';

  @override
  String get share => 'Chia sẻ';

  @override
  String get copy => 'Sao chép';

  @override
  String get paste => 'Dán';

  @override
  String get close => 'Đóng';

  @override
  String get open => 'Mở';

  @override
  String get refresh => 'Làm mới';

  @override
  String get update => 'Cập nhật';

  @override
  String get upload => 'Tải lên';

  @override
  String get download => 'Tải xuống';

  @override
  String get na => 'N/A';

  @override
  String get location => 'Vị trí';

  @override
  String get priceRange => 'Mức giá';

  @override
  String get tripDetail => 'Chi tiết chuyến đi';

  @override
  String get localTransport => 'Phương tiện nội bộ';

  @override
  String get noInfoAvailable => 'Không có thông tin';

  @override
  String get person => 'Người';

  @override
  String get people => 'Người';

  @override
  String get imageUnavailable => 'Hình ảnh không khả dụng';

  @override
  String get noItineraryAvailable => 'Không có lịch trình';

  @override
  String get noTripFound => 'Không tìm thấy chuyến đi';

  @override
  String get activity => 'Hoạt động';

  @override
  String get dailyItinerary => 'Lịch trình hàng ngày';

  @override
  String get accommodationSuggestions => 'Gợi ý chỗ ở';

  @override
  String get transportationDetails => 'Chi tiết di chuyển';

  @override
  String get failedDeleteTrip => 'Xóa chuyến đi thất bại';

  @override
  String get deleteTrip => 'Xóa chuyến đi?';

  @override
  String get tripDeleted => 'Đã xóa chuyến đi';

  @override
  String get deleteConfirmation => 'Bạn có chắc chắn muốn xóa chuyến đi tới';

  @override
  String get actionUndone => 'Hành động này không thể hoàn tác.';

  @override
  String get deleteSuccess => 'Xóa chuyến đi thành công';

  @override
  String get deleteError => 'Lỗi khi xóa chuyến đi';

  @override
  String get tripMayHaveBeenDeleted => 'Chuyến đi này có thể đã bị xóa';

  @override
  String get tips => 'Lời khuyên';

  @override
  String get noTipsAvailable => 'Không có lời khuyên nào';

  @override
  String get weatherForecast => 'Dự báo thời tiết';

  @override
  String get humidity => 'Độ ẩm';

  @override
  String get wind => 'Gió';

  @override
  String get visibility => 'Tầm nhìn';

  @override
  String get km => 'km';

  @override
  String get kmh => 'km/h';

  @override
  String get noWeatherData => 'Không có dữ liệu thời tiết';

  @override
  String get routeMap => 'Bản đồ lộ trình';

  @override
  String get estimatedBudget => 'Ngân sách dự kiến';

  @override
  String get weatherIn => 'Thời tiết tại';

  @override
  String get temperature => 'Nhiệt độ';

  @override
  String get feelsLike => 'Cảm giác như';

  @override
  String get windSpeed => 'Tốc độ gió';

  @override
  String get tempMin => 'Nhiệt độ thấp nhất';

  @override
  String get tempMax => 'Nhiệt độ cao nhất';

  @override
  String get ms => 'm/s';

  @override
  String get celsius => '°C';

  @override
  String get planYourTrip => 'Lên kế hoạch chuyến đi';

  @override
  String get creatingPerfectTrip => 'Đang tạo chuyến đi hoàn hảo cho bạn...';

  @override
  String stepOf(int current, int total) {
    return 'Bước $current trên $total';
  }

  @override
  String get datesAndBudget => 'Ngày & Ngân sách';

  @override
  String get travelDetails => 'Chi tiết du lịch';

  @override
  String get validationEnterDestination => 'Vui lòng nhập điểm đến';

  @override
  String get validationSelectTripType => 'Vui lòng chọn loại chuyến đi';

  @override
  String get validationSelectStartDate => 'Vui lòng chọn ngày bắt đầu';

  @override
  String get validationSelectEndDate => 'Vui lòng chọn ngày kết thúc';

  @override
  String get validationEnterBudget => 'Vui lòng nhập ngân sách';

  @override
  String get validationSelectInterest => 'Vui lòng chọn ít nhất một sở thích';

  @override
  String get validationSelectCompanion => 'Vui lòng chọn người đi cùng';

  @override
  String get validationSelectAccommodation => 'Vui lòng chọn loại chỗ ở';

  @override
  String get validationSelectTransport => 'Vui lòng chọn phương tiện di chuyển';

  @override
  String get validationSelectPace => 'Vui lòng chọn nhịp độ chuyến đi';

  @override
  String get validationSelectFood => 'Vui lòng chọn sở thích ăn uống';

  @override
  String get validationCompleteAll => 'Vui lòng hoàn thành tất cả các trường';

  @override
  String get failedCreateTrip => 'Tạo chuyến đi thất bại';

  @override
  String get createTrip => 'Tạo chuyến đi';

  @override
  String get select => 'Chọn';

  @override
  String get whenHowMuch => 'Khi nào & Bao nhiêu?';

  @override
  String get whenHowMuchDescription => 'Thiết lập thời gian và ngân sách';

  @override
  String get travelDates => 'Ngày du lịch';

  @override
  String get pleaseSelectStartDate => 'Vui lòng chọn ngày bắt đầu trước';

  @override
  String get pleaseSelectEndDate => 'Vui lòng chọn ngày kết thúc';

  @override
  String get destination_step_title => 'Bạn định đi đâu?';

  @override
  String get destination_step_subtitle =>
      'Cho chúng tôi biết về điểm đến của bạn';

  @override
  String get destination_label => 'Điểm đến';

  @override
  String get destination_hint => 'VD: Đà Nẵng, Việt Nam';

  @override
  String get starting_from_label => 'Khởi hành từ';

  @override
  String get starting_from_hint => 'VD: Hà Nội, Việt Nam';

  @override
  String get trip_type_label => 'Loại chuyến đi';

  @override
  String get personal_preferences_title => 'Sở thích của bạn';

  @override
  String get personal_preferences_subtitle =>
      'Giúp chúng tôi cá nhân hóa chuyến đi';

  @override
  String get traveling_with => 'Đi cùng với';

  @override
  String get interests => 'Sở thích';

  @override
  String get select_all_that_apply => 'Chọn tất cả những gì phù hợp';

  @override
  String get interest_nature => 'Thiên nhiên';

  @override
  String get interest_history => 'Lịch sử';

  @override
  String get interest_adventure => 'Phiêu lưu';

  @override
  String get interest_shopping => 'Mua sắm';

  @override
  String get interest_food => 'Ẩm thực';

  @override
  String get interest_art => 'Nghệ thuật';

  @override
  String get companion_solo => 'Đi một mình';

  @override
  String get companion_partner => 'Bạn đời/Người yêu';

  @override
  String get companion_family => 'Gia đình';

  @override
  String get companion_friends => 'Bạn bè';

  @override
  String get travel_preferences_title => 'Phong cách du lịch';

  @override
  String get travel_preferences_subtitle => 'Hoàn tất sở thích của bạn';

  @override
  String get accommodation => 'Chỗ ở';

  @override
  String get transportation => 'Di chuyển';

  @override
  String get trip_pace => 'Nhịp độ chuyến đi';

  @override
  String get food_preference => 'Sở thích ăn uống';

  @override
  String get accommodation_hotel => 'Khách sạn';

  @override
  String get accommodation_hostel => 'Nhà nghỉ';

  @override
  String get accommodation_airbnb => 'Airbnb';

  @override
  String get accommodation_resort => 'Resort';

  @override
  String get accommodation_camping => 'Cắm trại';

  @override
  String get transport_public => 'Phương tiện công cộng';

  @override
  String get transport_rental => 'Thuê xe tự lái';

  @override
  String get transport_taxi => 'Taxi / Uber / Grab';

  @override
  String get transport_walking => 'Đi bộ';

  @override
  String get transport_bicycle => 'Xe đạp';

  @override
  String get pace_relaxed => 'Thong thả';

  @override
  String get pace_moderate => 'Vừa phải';

  @override
  String get pace_fast => 'Nhanh/Dày đặc';

  @override
  String get food_local => 'Ẩm thực địa phương';

  @override
  String get food_vegetarian => 'Ăn chay';

  @override
  String get food_vegan => 'Ăn thuần chay';

  @override
  String get food_fast_food => 'Đồ ăn nhanh';

  @override
  String get food_fine_dining => 'Nhà hàng cao cấp';

  @override
  String get search_trips_hint => 'Tìm chuyến đi';

  @override
  String get search_initial_message => 'Nhập để tìm kiếm chuyến đi của bạn';

  @override
  String search_no_results(String query) {
    return 'Không tìm thấy chuyến đi nào cho \"$query\"';
  }

  @override
  String get mark_as_visited => 'Đánh dấu đã đi';

  @override
  String get visited => 'Đã đi';

  @override
  String get planned => 'Đã lên lịch';

  @override
  String get tripDifferentLanguageTitle => 'Ngôn ngữ chuyến đi không khớp';

  @override
  String tripDifferentLanguageMessage(Object newLang, Object oldLang) {
    return 'Chuyến đi này được tạo bằng $oldLang. Bạn có muốn tạo lại bằng $newLang không?';
  }

  @override
  String get regenerate => 'Tạo lại';

  @override
  String get keepOriginal => 'Giữ nguyên bản gốc';

  @override
  String get filterAll => 'Tất cả';

  @override
  String get filterFavorite => 'Yêu thích';

  @override
  String get tripsSummary => 'Tóm tắt chuyến đi';

  @override
  String get tripTypeAdventure => 'Khám phá';

  @override
  String get tripTypeRelaxation => 'Nghỉ dưỡng';

  @override
  String get tripTypeCultural => 'Văn hóa';

  @override
  String get tripTypeBusiness => 'Công tác';

  @override
  String get tripTypeRomantic => 'Lãng mạn';

  @override
  String get tripTypeFamily => 'Gia đình';

  @override
  String get trending_destinations_title => '🔥 Địa điểm Hot Nổi Bật';

  @override
  String get personalized_destinations_title => '✨ Dành Riêng Cho Bạn';

  @override
  String get you_might_like_title => '🌍 Có Thể Bạn Sẽ Thích';

  @override
  String get greeting_message => 'Chào bạn, hôm nay đi đâu nhỉ? 👋';

  @override
  String get no_recommendations_found => 'Không tìm thấy gợi ý phù hợp';

  @override
  String get clear_filters => 'Xóa bộ lọc';

  @override
  String get search_destination_hint_discovery => 'Tìm kiếm điểm đến mơ ước...';

  @override
  String get auth_welcome_back_title => 'Chào mừng trở lại!';

  @override
  String get auth_welcome_back_subtitle =>
      'Đăng nhập để tiếp tục khám phá thế giới cùng Trekko.';

  @override
  String get auth_forgot_password_question => 'Quên mật khẩu?';

  @override
  String get auth_or_divider => 'Hoặc';

  @override
  String get auth_continue_with_google => 'Tiếp tục với Google';

  @override
  String get auth_no_account_yet => 'Chưa có tài khoản?';

  @override
  String get auth_sign_up_now => 'Đăng ký ngay';

  @override
  String get add_must_visit_title => 'Thêm địa điểm bắt buộc (Tùy chọn)';

  @override
  String places_selected(int count) {
    return 'Đã chọn $count địa điểm';
  }

  @override
  String get error_select_destination_first =>
      'Vui lòng chọn Điểm đến ở bước 1 trước khi chọn địa điểm tham quan';

  @override
  String get select_must_visit_title => 'Chọn địa điểm bắt buộc';

  @override
  String at_destination_context(String destination) {
    return 'Tại $destination';
  }

  @override
  String get complete_profile_title => 'Hoàn thiện hồ sơ';

  @override
  String get complete_profile_greeting => 'Hãy cho chúng tôi biết về bạn';

  @override
  String get complete_profile_subtitle =>
      'Thông tin này sẽ giúp chúng tôi cá nhân hóa trải nghiệm du lịch của bạn.';

  @override
  String get dob_label => 'Ngày sinh';

  @override
  String get gender_label => 'Giới tính';

  @override
  String get country_label => 'Quốc gia';

  @override
  String get occupation_label => 'Nghề nghiệp';

  @override
  String get hobbies_title => 'Sở thích & Đam mê';

  @override
  String get hobbies_subtitle =>
      'Chọn các chủ đề bạn quan tâm để chúng tôi gợi ý điểm đến phù hợp.';

  @override
  String get gender_male => 'Nam';

  @override
  String get gender_female => 'Nữ';

  @override
  String get gender_other => 'Khác';

  @override
  String get finish_button => 'Hoàn tất';

  @override
  String get select_dob_error => 'Vui lòng chọn ngày sinh';

  @override
  String get select_gender_error => 'Vui lòng chọn giới tính';

  @override
  String get session_not_found_error =>
      'Không tìm thấy phiên đăng nhập. Vui lòng đăng nhập lại.';

  @override
  String get hobby_beach => 'Biển';

  @override
  String get hobby_mountain => 'Núi';

  @override
  String get hobby_culture => 'Văn hóa';

  @override
  String get hobby_food => 'Ẩm thực';

  @override
  String get hobby_relaxation => 'Nghỉ dưỡng';

  @override
  String get hobby_discovery => 'Khám phá';

  @override
  String get hobby_photography => 'Chụp ảnh';

  @override
  String get hobby_climbing => 'Leo núi';

  @override
  String get hobby_camping => 'Cắm trại';

  @override
  String get share_with => 'Chia sẻ với';

  @override
  String get not_interested => 'Không quan tâm';

  @override
  String get link_copied => 'Đã sao chép liên kết!';

  @override
  String get report => 'Báo cáo';

  @override
  String get thanks_feedback => 'Cảm ơn bạn đã phản hồi!';

  @override
  String get reportItemTitle => 'Báo cáo nội dung';

  @override
  String get reportReasonLabel => 'Lý do báo cáo';

  @override
  String get reportReasonIncorrectInfo => 'Thông tin không chính xác';

  @override
  String get reportReasonInappropriate => 'Nội dung không phù hợp';

  @override
  String get reportReasonSafety => 'Vấn đề an toàn';

  @override
  String get reportReasonSpam => 'Spam hoặc quảng cáo';

  @override
  String get reportReasonOther => 'Khác';

  @override
  String get reportDescriptionLabel => 'Mô tả chi tiết';

  @override
  String get reportDescriptionHint =>
      'Cho chúng tôi biết vấn đề bạn gặp phải...';

  @override
  String get reportDescriptionRequired => 'Vui lòng mô tả vấn đề.';

  @override
  String get submitReport => 'Gửi báo cáo';

  @override
  String get reportSubmitted => 'Đã gửi báo cáo. Cảm ơn bạn đã giúp cộng đồng.';

  @override
  String reportSubmitFailed(String error) {
    return 'Không gửi được báo cáo: $error';
  }

  @override
  String sharing_via(String destination, String platform) {
    return 'Đang chia sẻ \"$destination\" qua $platform...';
  }

  @override
  String get special_requirements_label => 'Yêu cầu đặc biệt (Không bắt buộc)';

  @override
  String get special_requirements_hint =>
      'VD: Tôi ăn chay, có người già đi cùng...';

  @override
  String get add_must_visit_label => 'Thêm địa điểm bắt buộc (Tùy chọn)';

  @override
  String get clear_all_selection => 'Xóa tất cả lựa chọn';

  @override
  String confirm_with_count(int count) {
    return 'Xác nhận ($count)';
  }

  @override
  String get chat_error => 'Xin lỗi, tôi đang gặp sự cố. Vui lòng thử lại sau.';

  @override
  String get chat_assistant_greeting => 'Chào bạn! 👋';

  @override
  String chat_assistant_subtitle(String destination) {
    return 'Tôi sẽ giúp bạn lên kế hoạch cho chuyến đi tới $destination. Hãy bắt đầu hỏi tôi bất kỳ điều gì!';
  }

  @override
  String get chat_suggestion_itinerary => 'Đề xuất lịch trình';

  @override
  String get chat_suggestion_places => 'Địa điểm nổi tiếng';

  @override
  String get chat_suggestion_tips => 'Lời khuyên du lịch';

  @override
  String get map_under_development => 'Bản đồ đang được phát triển';

  @override
  String get view_map => 'Xem bản đồ';

  @override
  String days_count(int count) {
    return '$count ngày';
  }

  @override
  String day_label(int day) {
    return 'Ngày $day';
  }

  @override
  String get about_this_place => 'Về địa điểm này';

  @override
  String get show_less => 'Ẩn bớt';

  @override
  String get read_more => 'Xem thêm';

  @override
  String get top_activities => 'Hoạt động nổi bật';

  @override
  String get nearby_places => '📍 Địa điểm lân cận';

  @override
  String get plan_itinerary_now => 'Lên lịch trình ngay';

  @override
  String get login_to_favorite_error => 'Vui lòng đăng nhập để yêu thích!';

  @override
  String get community_reviews => 'Nhận xét từ cộng đồng';

  @override
  String get see_all => 'Xem tất cả';

  @override
  String get your_rating => 'Đánh giá của bạn';

  @override
  String get share_experience_hint =>
      'Chia sẻ trải nghiệm thực tế của bạn về địa điểm này.';

  @override
  String get enter_review_hint => 'Nhập nhận xét của bạn...';

  @override
  String get update_review => 'Cập nhật đánh giá';

  @override
  String get send_review => 'Gửi đánh giá';

  @override
  String get no_reviews_yet =>
      'Chưa có nhận xét nào cho địa điểm này. Hãy là người đầu tiên đánh giá!';

  @override
  String get just_now => 'Vừa xong';

  @override
  String get anonymous_user => 'Người dùng';

  @override
  String get flexible => 'Linh hoạt';

  @override
  String get unknown => 'Chưa rõ';

  @override
  String get ideal => 'Lý tưởng';

  @override
  String get free => 'Miễn phí';

  @override
  String get advanced_filters => 'Bộ lọc nâng cao';

  @override
  String get place_categories => 'Danh mục địa điểm';

  @override
  String get budget_level_title => 'Mức ngân sách';

  @override
  String get suitable_for_title => 'Phù hợp cho';

  @override
  String get travel_season_title => 'Mùa du lịch';

  @override
  String get max_stay => 'Lưu trú tối đa';

  @override
  String get reset => 'Đặt lại';

  @override
  String get apply => 'Áp dụng';

  @override
  String get cat_beach => 'Biển';

  @override
  String get cat_mountain => 'Núi';

  @override
  String get cat_city => 'Thành phố';

  @override
  String get cat_culture => 'Văn hóa';

  @override
  String get budget_cheap => 'Giá rẻ';

  @override
  String get budget_medium => 'Trung bình';

  @override
  String get budget_luxury => 'Cao cấp';

  @override
  String get budget_daily_per_person => 'Ngân sách ước tính/người/ngày';

  @override
  String get budget_daily_estimate_note =>
      'Địa điểm chưa có số tiền cụ thể sẽ dùng mức ngân sách cũ để ước tính.';

  @override
  String get budget_daily_under_500k => 'Dưới 500.000đ/người/ngày';

  @override
  String get budget_daily_500k_to_1_5m => '500.000–1.500.000đ/người/ngày';

  @override
  String get budget_daily_over_1_5m => 'Trên 1.500.000đ/người/ngày';

  @override
  String get budget_total => 'Tổng cộng';

  @override
  String get budget_per_day => 'Mỗi ngày';

  @override
  String get couple => 'Cặp đôi';

  @override
  String get friends => 'Nhóm bạn';

  @override
  String get spring => 'Xuân';

  @override
  String get summer => 'Hạ';

  @override
  String get autumn => 'Thu';

  @override
  String get winter => 'Đông';

  @override
  String get clear_filters_short => 'Xóa lọc';

  @override
  String get trending => 'XU HƯỚNG';

  @override
  String likes_count(int count) {
    return '$count thích';
  }

  @override
  String get cat_resort => 'Nghỉ dưỡng';

  @override
  String search_error(Object error) {
    return 'Lỗi tìm kiếm: $error';
  }

  @override
  String get added_to_favorites => 'Đã thêm vào mục yêu thích';

  @override
  String get removed_from_favorites => 'Đã xóa khỏi mục yêu thích';

  @override
  String get noFavoritesYet => 'Chưa có chuyến đi yêu thích nào';

  @override
  String get noTripsThisMonth => 'Không có chuyến đi nào trong tháng này';

  @override
  String get noTripsLastMonth => 'Không có chuyến đi nào trong tháng trước';

  @override
  String get noTripsInSelectedMonth =>
      'Không có chuyến đi nào trong tháng được chọn';

  @override
  String get all => 'Tất cả';

  @override
  String get trip_history_title => 'Lịch sử hành trình';

  @override
  String get tab_visited => 'Đã đi';

  @override
  String get tab_recent => 'Xem gần đây';

  @override
  String get no_visited_trips_title => 'Bạn chưa hoàn thành chuyến đi nào';

  @override
  String get no_visited_trips_subtitle =>
      'Hãy bắt đầu hành trình mới và đánh dấu hoàn thành để lưu lại kỷ niệm tại đây!';

  @override
  String get no_recent_views_title => 'Bạn chưa xem địa điểm nào gần đây';

  @override
  String get no_recent_views_subtitle =>
      'Hãy khám phá các điểm đến hấp dẫn và chúng sẽ xuất hiện ở đây.';

  @override
  String error_occurred(String error) {
    return 'Đã xảy ra lỗi: $error';
  }

  @override
  String get error_loading_data => 'Không thể tải dữ liệu';

  @override
  String get please_try_again => 'Vui lòng thử lại sau.';

  @override
  String get yesterday => 'Hôm qua';

  @override
  String get mark_all_read_success => 'Đã đánh dấu đọc tất cả thông báo';

  @override
  String get update_error => 'Đã xảy ra lỗi khi cập nhật';

  @override
  String get please_login => 'Vui lòng đăng nhập';

  @override
  String get notifications_title => 'Thông báo';

  @override
  String get mark_all_read_tooltip => 'Đọc tất cả';

  @override
  String get filter_all => 'Tất cả';

  @override
  String get filter_latest => 'Mới nhất';

  @override
  String get filter_unread => 'Chưa đọc';

  @override
  String get no_notifications_found => 'Không có thông báo nào phù hợp';

  @override
  String get event_detail_hint => 'Nhấn để xem chi tiết lễ hội.';

  @override
  String get trip_ready_hint => 'Sẵn sàng cho chuyến đi nhé!';

  @override
  String get group_update_hint => 'Xem cập nhật mới từ nhóm.';

  @override
  String get view_detail_hint => 'Nhấn để xem chi tiết.';

  @override
  String get tools_title => 'Công cụ';

  @override
  String get currency_converter_title => 'Chuyển đổi tiền tệ';

  @override
  String get currency_converter_subtitle =>
      'Xem tỷ giá và quy đổi tiền tệ thời gian thực';

  @override
  String get phone_number => 'Số điện thoại';

  @override
  String get bio_label => 'Tiểu sử (Bio)';

  @override
  String get bio_hint => 'Hãy chia sẻ một chút về bản thân...';

  @override
  String get change_password => 'Đổi mật khẩu';

  @override
  String get change_password_success => 'Đổi mật khẩu thành công!';

  @override
  String get old_password => 'Mật khẩu cũ';

  @override
  String get new_password => 'Mật khẩu mới';

  @override
  String get confirm_new_password => 'Xác nhận mật khẩu mới';

  @override
  String get password_mismatch => 'Mật khẩu xác nhận không khớp';

  @override
  String get update_password => 'Cập nhật mật khẩu';

  @override
  String get password_min_length => 'Mật khẩu phải ít nhất 6 ký tự';

  @override
  String get privacy_security_title => 'Quyền riêng tư & Bảo mật';

  @override
  String get privacy_title => 'Quyền riêng tư';

  @override
  String get show_public_profile => 'Hiển thị hồ sơ công khai';

  @override
  String get show_public_profile_sub =>
      'Cho phép người khác xem các chuyến đi đã hoàn thành.';

  @override
  String get search_by_email_phone => 'Tìm kiếm qua Email/SĐT';

  @override
  String get search_by_email_phone_sub =>
      'Người khác có thể tìm thấy bạn qua email hoặc số điện thoại.';

  @override
  String get account_security => 'Bảo mật tài khoản';

  @override
  String get delete_account => 'Xóa tài khoản';

  @override
  String get confirm_delete_account => 'Xác nhận xóa tài khoản?';

  @override
  String get confirm_delete_account_sub =>
      'Tất cả dữ liệu chuyến đi, hình ảnh và cài đặt của bạn sẽ bị xóa vĩnh viễn. Hành động này không thể hoàn tác.';

  @override
  String get delete_request_sent =>
      'Yêu cầu đã được gửi. Chúng tôi sẽ xử lý trong 24h.';

  @override
  String get delete_permanently => 'XÓA VĨNH VIỄN';

  @override
  String get notification_settings_title => 'Cài đặt thông báo';

  @override
  String get trip_activity => 'Hoạt động chuyến đi';

  @override
  String get upcoming_trip_reminder => 'Nhắc nhở chuyến đi sắp tới';

  @override
  String get upcoming_trip_reminder_sub =>
      'Nhận thông báo về các chuyến đi bạn đã lên lịch.';

  @override
  String get group_updates => 'Cập nhật từ nhóm';

  @override
  String get group_updates_sub =>
      'Thông báo khi có thành viên mới hoặc tin nhắn trong nhóm.';

  @override
  String get news_events => 'Tin tức & Sự kiện';

  @override
  String get event_festival_notifications => 'Thông báo sự kiện & lễ hội';

  @override
  String get event_festival_notifications_sub =>
      'Cập nhật các lễ hội du lịch sắp diễn ra.';

  @override
  String get about_title => 'Giới thiệu';

  @override
  String get ai_travel_assistant => 'Trợ lý du lịch AI';

  @override
  String get version => 'Phiên bản 1.0.0';

  @override
  String get developed_with_passion =>
      'Được phát triển với niềm đam mê du lịch và sức mạnh của trí tuệ nhân tạo.';

  @override
  String get terms_conditions => 'Điều khoản';

  @override
  String get privacy_policy => 'Chính sách bảo mật';

  @override
  String get loading_data => 'Đang tải dữ liệu...';

  @override
  String get help_support_title => 'Trợ giúp & Hỗ trợ';

  @override
  String get faq_title => 'Câu hỏi thường gặp (FAQ)';

  @override
  String get faq_1_q => 'Làm sao để tạo một chuyến đi mới?';

  @override
  String get faq_1_a =>
      'Tại màn hình chính, nhấn vào nút \'+\' ở thanh điều hướng hoặc nút \'Lên kế hoạch\' để bắt đầu tạo hành trình.';

  @override
  String get faq_2_q => 'Cách đánh dấu chuyến đi đã hoàn thành?';

  @override
  String get faq_2_a =>
      'Vào chi tiết chuyến đi, nhấn vào biểu tượng Menu (ba chấm) và chọn \'Hoàn thành chuyến đi\'.';

  @override
  String get faq_3_q => 'Tôi có thể mời bạn bè tham gia chuyến đi như thế nào?';

  @override
  String get faq_3_a =>
      'Trong màn hình chi tiết chuyến đi, nhấn vào biểu tượng \'Thêm thành viên\' và nhập email của bạn bè.';

  @override
  String get still_need_help => 'Vẫn cần trợ giúp?';

  @override
  String get contact_support => 'Liên hệ hỗ trợ';

  @override
  String get send_email => 'Gửi email';

  @override
  String get joinGroup => 'Tham gia nhóm';

  @override
  String get joinGroupDescription =>
      'Nhập mã mời để tham gia chuyến đi cùng bạn bè';

  @override
  String get notifUpcomingTripTitle => 'Chuyến đi sắp tới!';

  @override
  String get notifNewMemberTitle => 'Thành viên mới gia nhập';

  @override
  String notifWeatherAlertTitle(String destination) {
    return 'Cảnh báo thời tiết tại $destination';
  }

  @override
  String notifUpcomingTripBody(String destination) {
    return 'Bạn có một chuyến đi đến $destination sắp bắt đầu. Đừng quên chuẩn bị hành lý nhé!';
  }

  @override
  String notifNewMemberBody(String memberName, String destination) {
    return '<b>$memberName</b> đã tham gia chuyến đi đến <b>$destination</b>.';
  }

  @override
  String get notifFestivalDanangTitle => 'Lễ hội pháo hoa quốc tế Đà Nẵng';

  @override
  String get notifFestivalHoiAnTitle => 'Lễ hội đèn lồng Hội An';

  @override
  String get notifFestivalDaLatTitle => 'Festival Hoa Đà Lạt';

  @override
  String get notifFestivalNhaTrangTitle => 'Festival Biển Nha Trang';

  @override
  String get notifFestivalDanangBody =>
      'Màn trình diễn pháo hoa quốc tế sắp thắp sáng bầu trời Đà Nẵng. Bạn đã sẵn sàng chưa?';

  @override
  String get notifFestivalHoiAnBody =>
      'Phố cổ Hội An sắp lung linh trong sắc đèn lồng. Một cơ hội check-in tuyệt vời!';

  @override
  String get notifFestivalDaLatBody =>
      'Thành phố ngàn hoa sắp bước vào lễ hội lớn nhất năm. Lên kế hoạch ngay nào!';

  @override
  String get notifFestivalNhaTrangBody =>
      'Nha Trang vẫy gọi với chuỗi sự kiện biển sôi động. Đừng bỏ lỡ nhé!';
}
