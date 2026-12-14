# Rules riêng cho project Sổ Thu Chi (`so_Thu_Chi`)

## 1. Độ chính xác tính toán (Bắt buộc)
- Tuyệt đối **không dùng `double`** để lưu trữ hay tính toán tiền tệ, tỷ giá, ngày công, giờ tăng ca, bảo hiểm hoặc thuế.
- Mọi phép tính phải đi qua `Decimal` / `Rational` trong `lib/core/math/money_math.dart`.
- Phép chia và nhân chia tỷ lệ trung gian phải dùng `Rational` (`MoneyMath.mulDiv`, `MoneyMath.divide`), giữ nguyên phần lẻ, không làm tròn sớm ở các bước trung gian.
- Dữ liệu tiền tệ trong SQLite luôn lưu nguyên chuỗi số chính xác ở cột `*_text` (`amount_text`, `base_amount_text`, `exchange_rate_text`, `limit_amount_text`, v.v.).

## 2. Cơ sở dữ liệu & Tối ưu truy xuất
- Giữ nguyên cấu trúc local-only SQLite (`lib/data/db/app_database.dart`), không tự ý thêm cloud sync hay backend ngoài khi chưa được yêu cầu.
- Mọi truy vấn danh sách giao dịch phải đi qua phân trang (`LIMIT`/`OFFSET` hoặc keyset) và sử dụng các cột đã đánh index (`tx_date`, `type`, `category_id`, `currency_code`, `base_amount_scaled`) hoặc FTS5 (`transactions_fts`).
- Không load toàn bộ bảng `transactions` vào RAM để lọc/tính bằng Dart khi có thể thu hẹp bằng `WHERE` trên SQLite trước.
- Bất kỳ thay đổi schema DB nào phải có chiến lược migration (`onUpgrade` / tăng `_dbVersion`) để không mất dữ liệu cá nhân đang dùng.

## 3. Tách biệt Style UI
- Toàn bộ màu sắc, typography, spacing, decoration phải đặt trong `lib/styles/` (`theme.dart`, `common_style.dart`, `home_style.dart`, `budget_style.dart`, `salary_style.dart`, `lock_style.dart`, export qua `index.dart`).
- Không viết style rải rác hoặc nhồi style lớn trực tiếp vào file Screen/Component.

## 4. Build & Kiểm thử
- Trước khi kết luận hoàn thành thay đổi code, bắt buộc chạy:
  - `flutter analyze` (phải đạt `No issues found`)
  - `flutter test` (pass toàn bộ test trong `test/`)
- Khi build APK cài cho máy cá nhân (OPPO `arm64-v8a`), ưu tiên lệnh nhanh:
  ```powershell
  flutter build apk --release --target-platform android-arm64 --no-tree-shake-icons
  ```
- Khi build Web preview, giữ flag `--no-tree-shake-icons` (vì icon danh mục được load động theo `icon_code` từ SQLite) và đảm bảo không dùng integer literal 64-bit trực tiếp gây lỗi `dart2js`.
