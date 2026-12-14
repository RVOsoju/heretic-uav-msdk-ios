# HereticUav — app telemetry iOS cho DJI MSDK V4

App iOS nhỏ (iOS 15+, iPhone) kết nối **DJI Mini 2 qua RC-N1** bằng **DJI Mobile SDK V4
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

## Build không cần Mac (GitHub Actions) — đường đã xanh

Workflow CI build IPA **unsigned** trên runner `macos-15` + Xcode 16.4 (repo public nên
minutes miễn phí; build xanh đầu tiên 14/12). Tải IPA về máy Windows để ký + sideload:

1. Mở tab **Actions** → chọn run xanh gần nhất (*Build iOS IPA (unsigned)*).
2. Kéo xuống mục **Artifacts** → click **HereticUav-unsigned-ipa** → tải file `.zip`.
3. Giải nén zip → lấy `HereticUav-unsigned.ipa`.

## Cài lên iPhone (sideload, ký free) — hướng dẫn từng bước

### A. Chuẩn bị trên laptop (Windows)

1. Cài **Apple Devices** app (Microsoft Store; hoặc iTunes bản cũ) — cần driver USB nhận iPhone.
2. Cài [Sideloadly](https://sideloadly.io) — cần **Apple ID free** (chưa có thì tạo tại appleid.apple.com).
3. Cắm iPhone 7 Plus vào laptop bằng cáp → trên iPhone bấm **Trust** máy tính này.
4. Ghi lại **IP của laptop** (`ipconfig` → IPv4, vd `192.168.1.10`) — app gửi UDP tới IP này.

### B. Ký + cài app

1. Mở `.ipa` trong Sideloadly → điền Apple ID → **Start**.
2. Chờ ký + cài xong (~1–2 phút) → icon **HereticUav** xuất hiện trên iPhone.
3. Nếu iPhone báo tin cậy: Cài đặt → Cài đặt chung → VPN & Quản lý thiết bị → **Trust**.

### C. Chạy thử trên iPhone (cần Mini 2 + RC-N1)

1. **Bật WiFi trên iPhone** — cùng mạng với laptop. App cần internet **lần đầu** để MSDK
   registration xác thực App Key với server DJI; UDP telemetry cũng đi qua WiFi này.
2. Bật **Mini 2** → bật **RC-N1** → nối cáp điện thoại vào RC.
3. Mở app → điền **IP laptop** vào ô "IP laptop" → màn hình status phải hiện:
   - SDK registration thành công → aircraft **Mini 2** connected
   - `GPS: CO fix | sat: N`
   - `lat/lon/alt/hdg/pitch` số chạy + `Gui: N packet` tăng đều ~3 Hz.

### D. Phía laptop (nhận telemetry)

Chạy HUD với `--telemetry` (listen port 8888) là nhận được ngay:

```bash
python heretic_phase4_hud.py --video <nguồn> --telemetry
```

Không thấy gói → kiểm tra theo thứ tự: iPhone cùng WiFi với laptop → đúng IP đã điền trong
app → Windows Firewall cho phép Python nhận UDP port 8888.

### E. Ký lại sau 7 ngày

Chứng chỉ free hết hạn sau **7 ngày** → mở lại Sideloadly, ký + cài lại (~5 phút).
Nhắc lại ký trước tuần demo.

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