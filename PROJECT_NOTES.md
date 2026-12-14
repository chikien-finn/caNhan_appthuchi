# PROJECT_NOTES — Sổ Thu Chi (`so_Thu_Chi`)

## Tổng quan kiến trúc
- **Stack:** Flutter (Dart), Riverpod (`flutter_riverpod`), SQLite (`sqflite` + `sqflite_common_ffi` + `sqflite_common_ffi_web`), `decimal` + `rational`, `local_auth` + `crypto`.
- **Mô hình lưu trữ:** Offline-first 100% local trên thiết bị, không cloud sync, không export/backup ngoài.

## Cấu trúc thư mục chính
- `lib/core/math/money_math.dart`: Engine tính toán `Decimal` / `Rational`, format giữ nguyên số lẻ, scale index `base_amount_scaled` (x10,000).
- `lib/core/security/lock_service.dart`: Khóa PIN 4 số (SHA-256 salted) + xác thực sinh trắc học (`local_auth`).
- `lib/core/providers/app_providers.dart`: Khởi tạo DB, repositories, `ThemeModeNotifier`, `dataVersionProvider`.
- `lib/data/db/app_database.dart` + `db_factory_io.dart` + `db_factory_stub.dart`: Schema SQLite, composite indexes, FTS5 (`transactions_fts` + triggers), hỗ trợ đa nền tảng (Android, Windows, Web).
- `lib/data/repositories/`: `TransactionRepository`, `CategoryRepository`, `CurrencyRepository`, `BudgetRepository`, `SalaryRepository`.
- `lib/features/transactions/`: Màn hình tổng quan tháng, tìm kiếm tức thì, lọc đa điều kiện, phân trang 30 dòng/lần, bottom sheet thêm/sửa giao dịch đa tiền tệ.
- `lib/features/budgets/`: Quản lý hạn mức chi tiêu theo danh mục từng tháng, cảnh báo ngưỡng (mặc định 80%) và vượt hạn mức.
- `lib/features/salary/`: `SalaryCalculator` (Lương tháng + công lẻ + OT 1.5x/2x/3x, Theo giờ/ca/sản phẩm, Net → Gross, BHXH/BHYT/BHTN, Thuế TNCN 7 bậc, miễn thuế phần chênh OT), lưu lịch sử & đẩy khoản thực lĩnh vào Thu nhập, kèm trang `SalaryGuideScreen`.
- `lib/features/settings/`: Dark/Light/System theme, khóa PIN/sinh trắc học, quản lý tiền tệ & tỷ giá, quản lý danh mục.
- `lib/styles/`: Tách toàn bộ style & theme khỏi UI screens.

## Lưu ý môi trường trên máy
- `GRADLE_USER_HOME` và `PUB_CACHE` đặt trên ổ `D:\AppData\` để đồng nhất root ổ đĩa với project (`D:\03_CaNhan\AI_app\so_Thu_Chi`), tránh lỗi Kotlin incremental cache khác ổ đĩa (`C:` vs `D:`).
- `android/gradle.properties` đã bật `org.gradle.parallel=true`, `org.gradle.caching=true`, `org.gradle.daemon=true`.
