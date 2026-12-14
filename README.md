# HereticUav — app telemetry iOS cho DJI MSDK V4

App iOS nhỏ (iOS 13+, iPhone) kết nối **DJI Mini 2 qua RC-N1** bằng **DJI Mobile SDK V4
(4.16.2)**, đọc telemetry bay và gửi **UDP JSON** ~3 Hz tới một máy tính cùng mạng LAN:

```json
{"id":"uav","lat":10.12345,"lon":106.45678,"alt":25.3,"hdg":172.5,"pitch":-30.0}
```

- Field: `lat`/`lon` degree WGS-84; `alt` mét (áp kế, tương đối điểm cất cánh);
  `hdg` degree [-180, 180] (0 = Bắc, += Đông); `pitch` degree (0 = ngang, âm = chui xuống).
- Chỉ gửi khi có GPS fix hợp lệ; mất fix / mất WiFi → phía người nhận tự phát hiện gói cũ,
  app không retry.
- App **không** phát video, **không** chạy AI trên điện thoại — chỉ telemetry.

## Build local (cần macOS + Xcode 15+)

```bash
brew install xcodegen cocoapods
xcodegen generate                 # sinh HereticUav.xcodeproj + Info.plist
# dán App Key thật (từ DJI Developer) vào Info.plist, khóa DJISDKAppKey
pod install                       # 3 pod DJI chính hãng
open HereticUav.xcworkspace       # chạy trên thiết bị thật (cáp USB)
```

App Key: đăng ký free tại [DJI Developer](https://developer.dji.com), tạo app với bundle ID
`com.rvosju.hereticuav` (phải trùng `PRODUCT_BUNDLE_IDENTIFIER` trong `project.yml`).

## Build không cần Mac (GitHub Actions)

Workflow CI của repo này build IPA **unsigned** trên runner macOS free của GitHub và để
artifact trong phần Artifacts của mỗi run. Tải artifact về máy Windows/macOS để ký.

## Cài lên iPhone (sideload, ký free)

1. Lấy file `.ipa` (artifact CI hoặc build local).
2. Cài [Sideloadly](https://sideloadly.io) + dùng Apple ID free.
3. Cắm iPhone bằng cáp → kéo IPA vào Sideloadly → đăng nhập Apple ID → Start.
4. Trên iPhone: Cài đặt → Cài đặt chung → VPN & Quản lý thiết bị → Trust app.
5. Chứng chỉ free hết hạn sau **7 ngày** → mở lại Sideloadly, ký + cài lại (~5 phút).

## Yêu cầu mạng

iPhone và máy nhận UDP phải **cùng một mạng WiFi/LAN**. RC-N1 không phát WiFi — dùng
WiFi nhà/trường hoặc hotspot từ điện thoại/máy khác.

## Cấu trúc

| File | Trách nhiệm |
|---|---|
| `project.yml` | XcodeGen spec — sinh project + Info.plist (placeholder `DJISDKAppKey`) |
| `Podfile` | 3 pod DJI chính hãng (SDK, Widget, safety DB) |
| `Sources/AppDelegate.swift` | Entry point, wiring các module |
| `Sources/SDKConnectionManager.swift` | Đăng ký SDK, kết nối aircraft, gán delegate |
| `Sources/TelemetrySampler.swift` | Cache state từ delegate, lấy mẫu 3 Hz, chuẩn hóa đơn vị |
| `Sources/UdpTelemetrySender.swift` | Encode JSON + gửi UDP fire-and-forget |
| `Sources/StatusViewController.swift` | Màn hình status + ô nhập IP máy nhận |