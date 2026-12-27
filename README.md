# ks_permission

Kiểm tra và xin quyền cho app Flutter, dùng chung cho nhiều dự án.

- **Không dính giao diện.** Thư viện chỉ gọi hộp thoại của hệ thống rồi trả kết quả. Giải thích thế nào, báo lỗi ra sao là do app.
- **Dùng quyền nào khai báo quyền đó.** Thư viện không tự thêm quyền nào vào app.
- **Tự lo khác biệt giữa các đời máy**, ví dụ lưu ảnh từ Android 10 thì không cần xin gì.

## Cài

```yaml
dependencies:
  ks_permission:
    git:
      url: https://github.com/KIddoKg/Ks_permission.git
      ref: v0.1.0
```

## Dùng

Cần quyền lúc nào thì gọi lúc đó, không phải khởi tạo gì:

```dart
import 'package:ks_permission/ks_permission.dart';

final result = await KSPermission.camera.request();
if (result.isGranted) openCamera();
```

| Hàm | Làm gì |
|---|---|
| `KSPermission.camera.check()` | Xem đang có quyền chưa, không hiện gì |
| `KSPermission.camera.request()` | Hiện hộp thoại hệ thống nếu cần, rồi trả kết quả |
| `KSPermission.openSettings()` | Mở trang Cài đặt của app |

`request()` không hiện gì khi quyền đã có hoặc đã bị chặn. Bấm hai lần liên tiếp chỉ hiện một hộp thoại.

### Kết quả

| Kết quả | Nghĩa là | Thường làm gì |
|---|---|---|
| `granted` | Dùng được | Chạy tính năng |
| `denied` | Chưa có, vẫn hỏi lại được | Bỏ qua hoặc nhắc nhẹ |
| `blocked` | Bị từ chối hẳn, hệ thống không hỏi nữa | Mời người dùng vào Cài đặt |

### Gắn giao diện của app

Muốn giải thích trước khi hỏi thì viết một hàm trong app, dùng hộp thoại nào cũng được:

```dart
Future<bool> ensureCamera(BuildContext context) async {
  var result = await KSPermission.camera.check();

  if (result.isDenied) {
    if (!await showMyExplainDialog(context)) return false;
    result = await KSPermission.camera.request();
  } else if (result.isBlocked) {
    if (await showMySettingsDialog(context)) await KSPermission.openSettings();
  }
  return result.isGranted;
}
```

### Quyền có sẵn

| Quyền | Dùng khi |
|---|---|
| `camera` | Chụp ảnh, quét mã |
| `microphone` | Ghi âm |
| `notification` | Gửi thông báo |
| `location` | Lấy vị trí khi đang mở app |
| `photos` | Đọc thư viện ảnh. Chọn ảnh bằng `image_picker` thì không cần |
| `saveToGallery` | Lưu ảnh về máy |
| `bluetooth` | Quét và kết nối thiết bị BLE |

Quyền chưa có sẵn thì tự tạo:

```dart
final contacts = KSPermission('contacts', (_) => [Permission.contacts]);
await contacts.request();
```

## Khai báo ở Android và iOS

Chỉ thêm dòng của quyền app dùng. Thiếu khai báo thì kết quả luôn là `denied` hoặc `blocked`, thiếu `Info.plist` thì iOS tắt app.

| Quyền | AndroidManifest | Info.plist | Podfile |
|---|---|---|---|
| `camera` | `CAMERA` | `NSCameraUsageDescription` | `PERMISSION_CAMERA=1` |
| `microphone` | `RECORD_AUDIO` | `NSMicrophoneUsageDescription` | `PERMISSION_MICROPHONE=1` |
| `notification` | `POST_NOTIFICATIONS` | | `PERMISSION_NOTIFICATIONS=1` |
| `location` | `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION` | `NSLocationWhenInUseUsageDescription` | `PERMISSION_LOCATION=1` |
| `photos` | `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE` (đến SDK 32) | `NSPhotoLibraryUsageDescription` | `PERMISSION_PHOTOS=1` |
| `saveToGallery` | `WRITE_EXTERNAL_STORAGE` (đến SDK 28) | `NSPhotoLibraryUsageDescription`, `NSPhotoLibraryAddUsageDescription` | `PERMISSION_PHOTOS=1` |
| `bluetooth` | `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`; `BLUETOOTH`, `BLUETOOTH_ADMIN`, `ACCESS_FINE_LOCATION` (đến SDK 30) | `NSBluetoothAlwaysUsageDescription` | `PERMISSION_BLUETOOTH=1` |

"Đến SDK 32" nghĩa là thêm `android:maxSdkVersion="32"`. Dòng Podfile đặt trong `GCC_PREPROCESSOR_DEFINITIONS`. Xem mẫu đủ trong [AndroidManifest.xml](example/android/app/src/main/AndroidManifest.xml), [Info.plist](example/ios/Runner/Info.plist) và [Podfile](example/ios/Podfile) của app mẫu.

`bluetooth` chỉ lo phần quyền. Bluetooth đang bật hay tắt thì app tự kiểm tra.

## Chạy thử

App mẫu trong `example/` có nút kiểm tra và xin từng quyền, kèm nút mở Cài đặt:

```bash
cd example
flutter run
```

Muốn hỏi lại từ đầu thì xoá app khỏi máy rồi chạy lại.
