# Hướng dẫn tích hợp và build trên GitHub Actions

## Cấu trúc gói đã đóng gói
- `.github/workflows/ios-ipa.yml`: Workflow tự động cài XcodeGen, tạo `.xcodeproj` từ `project.yml`, build bản Release iOS với `CODE_SIGNING_ALLOWED=NO` và đóng gói thành artifact `TyGiaVietNam-unsigned-IPA`.
- `project.yml`: Cấu hình dự án XcodeGen cho iOS 17.0+.
- `TyGiaVietNam/Services/MarketModels.swift`: Model dữ liệu tỷ giá, giá vàng, lãi suất và dữ liệu dự phòng cục bộ.
- `TyGiaVietNam/Services/CacheManager.swift`: Lưu cache 15 phút để tối ưu hiệu năng và giảm gọi mạng.
- `TyGiaVietNam/Services/MarketDataService.swift`: Tích hợp sẵn nguồn miễn phí không cần API key (`open.er-api.com` cho tỷ giá ngoại tệ quy đổi VND, `vang.today` cho giá vàng, và file JSON tĩnh `data/interest_rates.json` cho lãi suất).
- `data/interest_rates.json`: Bảng lãi suất tham khảo lưu trực tiếp trên GitHub.

## Cách đưa vào repository hiện tại
1. Giải nén file `TyGiaVietNam_GitHub_Package.zip` và chép đè/bổ sung các thư mục (`.github`, `TyGiaVietNam/Services`, `data`, `project.yml`) vào thư mục gốc repository của bạn (nơi đã có sẵn `TyGiaVietNamApp.swift`, `ContentView.swift` và `Assets.xcassets`).
2. (Tùy chọn) Mở `TyGiaVietNam/Services/MarketDataService.swift` và thay `YOUR_USER/YOUR_REPO` bằng tên GitHub của bạn để app tải lãi suất trực tiếp từ repo.
3. Đẩy code lên GitHub (`git push`), mở tab **Actions** → **Build unsigned iOS IPA** → **Run workflow**.
4. Tải file `TyGiaVietNam-unsigned-IPA` tại mục **Artifacts** sau khi workflow chạy xong.
