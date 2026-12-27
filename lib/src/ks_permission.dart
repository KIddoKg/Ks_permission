import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:permission_handler/permission_handler.dart' as handler;

/// Where a permission stands.
enum KSPermissionResult {
  /// Ready to use.
  granted,

  /// Not granted; the system can still ask.
  denied,

  /// Refused for good. Only [KSPermission.openSettings] can change it.
  blocked;

  bool get isGranted => this == granted;
  bool get isDenied => this == denied;
  bool get isBlocked => this == blocked;
}

/// The device a permission is resolved for. [androidSdk] is null on iOS.
class KSDevice {
  const KSDevice.ios() : androidSdk = null;
  const KSDevice.android(int sdk) : androidSdk = sdk;

  final int? androidSdk;

  bool get isIOS => androidSdk == null;
}

/// One thing the app wants to do, and the system permissions it takes.
///
/// Only the system prompt is ever shown. What to tell the user before or after
/// is up to the app, from the [KSPermissionResult].
class KSPermission {
  /// For a permission without a ready-made constant. [resolve] may return an
  /// empty list on devices where there is nothing to ask for.
  const KSPermission(this.name, this.resolve);

  /// Unique in the app.
  final String name;

  /// System permissions needed on this device.
  final List<Permission> Function(KSDevice device) resolve;

  static const camera = KSPermission('camera', _camera);
  static const microphone = KSPermission('microphone', _microphone);
  static const notification = KSPermission('notification', _notification);

  /// Location while the app is in use.
  static const location = KSPermission('location', _location);

  /// Reading the photo library. The system photo picker does not need it.
  static const photos = KSPermission('photos', _photos);

  /// Saving a photo to the library. Nothing to ask for from Android 10 on.
  static const saveToGallery = KSPermission('saveToGallery', _saveToGallery);

  /// Finding and connecting to BLE devices. Android 11 and older also need
  /// the location.
  static const bluetooth = KSPermission('bluetooth', _bluetooth);

  static KSDevice? _device;
  static Future<void> _lastRequest = Future.value();
  static final Map<String, Future<KSPermissionResult>> _running = {};

  /// Where the permission stands now. Never shows anything.
  Future<KSPermissionResult> check() async => _resultOf([
        for (final p in resolve(await _currentDevice())) await p.status,
      ]);

  /// Shows the system prompt when needed and returns the answer.
  ///
  /// Shows nothing when already granted or blocked. Calling it again while the
  /// prompt is open returns the same answer; two different permissions are
  /// asked one after the other.
  Future<KSPermissionResult> request() =>
      _running[name] ??= _enqueue().whenComplete(() {
        _running.remove(name);
      });

  /// Opens the app's page in the system Settings.
  static Future<bool> openSettings() => handler.openAppSettings();

  /// Pretends to run on [device]; null goes back to the real one.
  @visibleForTesting
  static void debugSetDevice(KSDevice? device) => _device = device;

  /// The system refuses a request made while another one is open.
  Future<KSPermissionResult> _enqueue() {
    final result = _lastRequest.then((_) => _ask());
    _lastRequest = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<KSPermissionResult> _ask() async {
    final current = await check();
    if (!current.isDenied) return current;
    final answers = await resolve(await _currentDevice()).request();
    return _resultOf(answers.values);
  }

  static KSPermissionResult _resultOf(Iterable<PermissionStatus> statuses) {
    if (statuses.any((s) => s.isPermanentlyDenied || s.isRestricted)) {
      return KSPermissionResult.blocked;
    }
    final granted =
        statuses.every((s) => s.isGranted || s.isLimited || s.isProvisional);
    return granted ? KSPermissionResult.granted : KSPermissionResult.denied;
  }

  static Future<KSDevice> _currentDevice() async =>
      _device ??= defaultTargetPlatform == TargetPlatform.android
          ? KSDevice.android(
              (await DeviceInfoPlugin().androidInfo).version.sdkInt)
          : const KSDevice.ios();

  static List<Permission> _camera(KSDevice _) => [Permission.camera];

  static List<Permission> _microphone(KSDevice _) => [Permission.microphone];

  static List<Permission> _notification(KSDevice _) =>
      [Permission.notification];

  static List<Permission> _location(KSDevice _) =>
      [Permission.locationWhenInUse];

  static List<Permission> _photos(KSDevice device) =>
      device.isIOS || device.androidSdk! >= 33
          ? [Permission.photos]
          : [Permission.storage];

  static List<Permission> _saveToGallery(KSDevice device) {
    if (device.isIOS) return [Permission.photos];
    return device.androidSdk! >= 29 ? [] : [Permission.storage];
  }

  static List<Permission> _bluetooth(KSDevice device) {
    if (device.isIOS) return [Permission.bluetooth];
    return device.androidSdk! >= 31
        ? [Permission.bluetoothScan, Permission.bluetoothConnect]
        : [Permission.bluetooth, Permission.locationWhenInUse];
  }

  @override
  String toString() => 'KSPermission($name)';
}
