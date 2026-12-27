import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_permission_example/main.dart';

void main() {
  testWidgets('lists every permission on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ExampleApp());
    expect(find.text('Xin quyền'), findsNWidgets(7));
    expect(tester.takeException(), isNull);
  });
}
