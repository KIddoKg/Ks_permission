import 'package:flutter/material.dart';
import 'package:ks_permission/ks_permission.dart';

void main() => runApp(const ExampleApp());

/// Permissions to try. An app of your own lists only the ones it uses.
const _permissions = [
  (KSPermission.camera, 'Camera', Icons.photo_camera_outlined),
  (KSPermission.microphone, 'Micro', Icons.mic_none),
  (KSPermission.notification, 'Thông báo', Icons.notifications_none),
  (KSPermission.location, 'Vị trí', Icons.location_on_outlined),
  (KSPermission.photos, 'Đọc thư viện ảnh', Icons.photo_library_outlined),
  (KSPermission.saveToGallery, 'Lưu ảnh về máy', Icons.save_alt),
  (KSPermission.bluetooth, 'Bluetooth', Icons.bluetooth),
];

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ks_permission',
        theme: ThemeData(colorSchemeSeed: Colors.indigo),
        home: const PermissionListPage(),
      );
}

class PermissionListPage extends StatefulWidget {
  const PermissionListPage({super.key});

  @override
  State<PermissionListPage> createState() => _PermissionListPageState();
}

class _PermissionListPageState extends State<PermissionListPage> {
  final _results = <String, KSPermissionResult>{};
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Coming back from Settings may have changed anything.
    _lifecycle = AppLifecycleListener(onResume: _checkAll);
    _checkAll();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkAll() async {
    for (final (permission, _, _) in _permissions) {
      await _run(permission, permission.check);
    }
  }

  Future<void> _run(
    KSPermission permission,
    Future<KSPermissionResult> Function() action,
  ) async {
    final result = await action();
    if (mounted) setState(() => _results[permission.name] = result);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('ks_permission'),
          actions: [
            TextButton.icon(
              onPressed: KSPermission.openSettings,
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Mở Cài đặt'),
            ),
          ],
        ),
        body: ListView.separated(
          itemCount: _permissions.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final (permission, label, icon) = _permissions[i];
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(icon),
                      const SizedBox(width: 12),
                      Expanded(child: Text(label)),
                      _ResultText(_results[permission.name]),
                    ],
                  ),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    overflowAlignment: OverflowBarAlignment.end,
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => _run(permission, permission.check),
                        child: const Text('Kiểm tra'),
                      ),
                      FilledButton.tonal(
                        onPressed: () => _run(permission, permission.request),
                        child: const Text('Xin quyền'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
}

class _ResultText extends StatelessWidget {
  const _ResultText(this.result);

  final KSPermissionResult? result;

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (result) {
      null => ('...', Colors.grey),
      KSPermissionResult.granted => ('granted', Colors.green.shade700),
      KSPermissionResult.denied => ('denied', Colors.orange.shade800),
      KSPermissionResult.blocked => ('blocked', Colors.red.shade700),
    };
    return Text(text, style: TextStyle(color: color));
  }
}
