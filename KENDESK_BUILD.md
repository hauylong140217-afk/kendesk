# KenDesk — Hướng dẫn Build & Phát hành (dựa trên RustDesk 1.5.5)

Mã nguồn này đã được chuyển đổi thương hiệu (rebrand) từ **RustDesk 1.5.5** sang **KenDesk** cho toàn bộ nền tảng (Windows, Android, macOS, Linux, iOS).

## 1. Những gì đã được đổi sang KenDesk

- **Lõi Rust (`src/common.rs`, `src/core_main.rs`, `Cargo.toml`)**:
  - Đặt `DEFAULT_APP_NAME = "KenDesk"` và khởi tạo `APP_NAME` ngay khi khởi động (`global_init()` và `core_main()`).
  - Hệ thống dịch đa ngôn ngữ (`src/lang.rs`) tự động thay toàn bộ chuỗi `"RustDesk"` thành `"KenDesk"` trên hơn 50 ngôn ngữ (bao gồm tiếng Việt).
  - Tự động kích hoạt chế độ custom client (ẩn quảng cáo RustDesk Pro và không bị tự động ghi đè bởi bản cập nhật chính thức của RustDesk).
  - Hỗ trợ giao thức đường dẫn sâu (deep link) `kendesk://` (và vẫn tương thích ngược `rustdesk://`).
- **Bộ Logo & Icon KenDesk mới**:
  - Windows: `res/icon.ico`, `res/tray-icon.ico`, `flutter/windows/runner/resources/app_icon.ico`
  - macOS: `flutter/macos/Runner/AppIcon.icns`, `res/mac-icon.png`, `res/mac-tray-*.png`
  - Android: toàn bộ `mipmap-mdpi` đến `mipmap-xxxhdpi` (`ic_launcher`, `ic_launcher_round`, `ic_launcher_foreground`)
  - iOS: toàn bộ bộ `AppIcon.appiconset`
  - Flutter & Linux: `flutter/assets/icon.svg`, `res/logo.svg`, `res/logo-header.svg`, `res/scalable.svg`, `res/32x32.png`..`128x128@2x.png`
- **Cấu hình nền tảng**:
  - Windows: `flutter/windows/runner/Runner.rc` (ProductName, FileDescription, CompanyName), `main.cpp`, và `res/msi/preprocess.py` (MSI installer).
  - Android: `flutter/android/app/src/main/AndroidManifest.xml` & `strings.xml` (`KenDesk`, `KenDesk Input`).
  - macOS: `AppInfo.xcconfig` (`KenDesk.app`), `Info.plist`, `MainMenu.xib`, `project.pbxproj`.
  - iOS: `flutter/ios/Runner/Info.plist`.
  - Linux: `flutter/linux/my_application.cc`, `res/rustdesk.desktop`, `res/rustdesk-link.desktop`, `res/rustdesk.service`.
- **GitHub Actions (`.github/workflows/`)**:
  - Cập nhật `flutter-build.yml`, `flutter-tag.yml` (**KenDesk Release Build**) và tắt cron chạy hằng ngày trong `flutter-nightly.yml` để không tốn phút GitHub Actions.

---

## 2. Cách Build tự động trên GitHub Actions (Không cần cài Rust/Flutter trên máy)

### Bước 1: Tạo Repository trên GitHub
1. Vào [github.com/new](https://github.com/new) và tạo một repository mới (ví dụ: `kendesk`).
2. Vào **Settings → Actions → General → Workflow permissions**, chọn **Read and write permissions** rồi bấm **Save** (để GitHub Actions được quyền tạo Release và tải file cài đặt lên).

### Bước 2: Đẩy mã nguồn lên GitHub (nhớ thêm submodule `libs/hbb_common`)
Cài [Git for Windows](https://git-scm.com/download/win) (chỉ cần Git, không cần Rust hay Flutter), mở PowerShell trong thư mục `rustdesk-1.5.5` và chạy:

```powershell
git init
git submodule add https://github.com/rustdesk/hbb_common libs/hbb_common
git add .
git commit -m "Initial KenDesk rebrand from RustDesk 1.5.5"
git branch -M main
git remote add origin https://github.com/<TEN_TAI_KHOAN>/kendesk.git
git push -u origin main
```

> **Lưu ý quan trọng:** Lệnh `git submodule add https://github.com/rustdesk/hbb_common libs/hbb_common` là bắt buộc vì bản nén `.zip` ban đầu chưa chứa commit submodule `hbb_common`.

### Bước 3: Chạy Build trên GitHub Actions
1. Mở repository trên GitHub → chọn tab **Actions**.
2. Ở cột bên trái, chọn **KenDesk Release Build**.
3. Bấm **Run workflow** → giữ nguyên hoặc nhập tên phiên bản (ví dụ `v1.5.5-kendesk`) → bấm **Run workflow**.
4. Chờ quá trình build hoàn tất (thường khoảng 20–40 phút cho tất cả nền tảng).
5. Vào mục **Releases** bên phải trang chính repository để tải về các file cài đặt:
   - Windows: `.exe` và `.msi` (x86_64 / arm64)
   - Android: `.apk`
   - macOS: `.dmg`
   - Linux: `.deb`, `.rpm`, `.AppImage`

---

## 3. Tùy chỉnh Server riêng (ID / Relay Server)

Hiện tại KenDesk giữ cấu hình mặc định: người dùng có thể tự nhập địa chỉ ID Server, Relay Server và Key trong mục **Cài đặt (Settings) → Mạng (Network) → Máy chủ ID/Chuyển tiếp (ID/Relay Server)** ngay trong ứng dụng.

Nếu sau này bạn muốn thay đổi logo, chỉ cần chạy lại hoặc chỉnh sửa file icon trong `res/` và `flutter/`.
