import 'package:flutter_test/flutter_test.dart';
import 'package:ks_permission/ks_permission.dart';
import 'package:permission_handler_platform_interface/permission_handler_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Answers from [status] and [onRequest]; anything unlisted is denied. Throws
/// on overlapping requests, as the real plugin does.
class FakeHandler extends PermissionHandlerPlatform
    with MockPlatformInterfaceMixin {
  final status = <Permission, PermissionStatus>{};
  final onRequest = <Permission, PermissionStatus>{};
  final requested = <Permission>[];
  int settingsOpened = 0;
  bool _open = false;

  @override
  Future<PermissionStatus> checkPermissionStatus(Permission permission) async =>
      status[permission] ?? PermissionStatus.denied;

  @override
  Future<Map<Permission, PermissionStatus>> requestPermissions(
    List<Permission> permissions,
  ) async {
    if (_open) throw StateError('A request is already running');
    _open = true;
    requested.addAll(permissions);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    _open = false;
    return {
      for (final p in permissions) p: onRequest[p] ?? PermissionStatus.denied,
    };
  }

  @override
  Future<bool> openAppSettings() async {
    settingsOpened++;
    return true;
  }
}

void main() {
  late FakeHandler handler;

  setUp(() {
    PermissionHandlerPlatform.instance = handler = FakeHandler();
    KSPermission.debugSetDevice(const KSDevice.android(34));
  });

  group('permissions per device', () {
    test('saving a photo asks nothing from Android 10 on', () {
      final resolve = KSPermission.saveToGallery.resolve;
      expect(resolve(const KSDevice.android(34)), isEmpty);
      expect(resolve(const KSDevice.android(29)), isEmpty);
      expect(resolve(const KSDevice.android(28)), [Permission.storage]);
      expect(resolve(const KSDevice.ios()), [Permission.photos]);
    });

    test('reading photos uses storage before Android 13', () {
      final resolve = KSPermission.photos.resolve;
      expect(resolve(const KSDevice.android(33)), [Permission.photos]);
      expect(resolve(const KSDevice.android(32)), [Permission.storage]);
      expect(resolve(const KSDevice.ios()), [Permission.photos]);
    });

    test('bluetooth needs the location only up to Android 11', () {
      final resolve = KSPermission.bluetooth.resolve;
      expect(resolve(const KSDevice.android(31)),
          [Permission.bluetoothScan, Permission.bluetoothConnect]);
      expect(resolve(const KSDevice.android(30)),
          [Permission.bluetooth, Permission.locationWhenInUse]);
      expect(resolve(const KSDevice.ios()), [Permission.bluetooth]);
    });
  });

  group('check', () {
    test('never prompts', () async {
      expect(await KSPermission.camera.check(), KSPermissionResult.denied);
      expect(handler.requested, isEmpty);
    });

    test('limited and provisional count as granted', () async {
      handler.status[Permission.photos] = PermissionStatus.limited;
      handler.status[Permission.notification] = PermissionStatus.provisional;
      expect((await KSPermission.photos.check()).isGranted, isTrue);
      expect((await KSPermission.notification.check()).isGranted, isTrue);
    });

    test('nothing needed is granted', () async {
      expect((await KSPermission.saveToGallery.check()).isGranted, isTrue);
    });
  });

  group('request', () {
    test('returns the answer of the prompt', () async {
      handler.onRequest[Permission.camera] = PermissionStatus.granted;
      expect((await KSPermission.camera.request()).isGranted, isTrue);
      expect((await KSPermission.microphone.request()).isDenied, isTrue);
      expect(handler.requested, [Permission.camera, Permission.microphone]);
    });

    test('does not prompt when granted or blocked', () async {
      handler.status[Permission.camera] = PermissionStatus.granted;
      handler.status[Permission.microphone] =
          PermissionStatus.permanentlyDenied;
      expect((await KSPermission.camera.request()).isGranted, isTrue);
      expect((await KSPermission.microphone.request()).isBlocked, isTrue);
      expect(handler.requested, isEmpty);
    });

    test('refused for good in the prompt is blocked', () async {
      handler.onRequest[Permission.camera] = PermissionStatus.permanentlyDenied;
      expect((await KSPermission.camera.request()).isBlocked, isTrue);
    });

    test('one refusal out of two is a refusal', () async {
      handler.onRequest[Permission.bluetoothScan] = PermissionStatus.granted;
      expect((await KSPermission.bluetooth.request()).isDenied, isTrue);
    });

    test('twice at once prompts once', () async {
      handler.onRequest[Permission.camera] = PermissionStatus.granted;
      final results = await Future.wait(
          [KSPermission.camera.request(), KSPermission.camera.request()]);
      expect(results.every((r) => r.isGranted), isTrue);
      expect(handler.requested, [Permission.camera]);
    });

    test('two permissions at once are asked in turn', () async {
      await Future.wait(
          [KSPermission.camera.request(), KSPermission.location.request()]);
      expect(
          handler.requested, [Permission.camera, Permission.locationWhenInUse]);
    });

    test('can prompt again after a refusal', () async {
      await KSPermission.camera.request();
      await KSPermission.camera.request();
      expect(handler.requested, [Permission.camera, Permission.camera]);
    });

    test('an app can add its own permission', () async {
      final contacts = KSPermission('contacts', (_) => [Permission.contacts]);
      handler.onRequest[Permission.contacts] = PermissionStatus.granted;
      expect((await contacts.request()).isGranted, isTrue);
    });
  });

  test('openSettings opens the system Settings', () async {
    expect(await KSPermission.openSettings(), isTrue);
    expect(handler.settingsOpened, 1);
  });
}
