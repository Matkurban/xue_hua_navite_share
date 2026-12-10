import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_navite_share_example/main.dart';

void main() {
  const channel = MethodChannel('xue_hua_navite_share');

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          switch (call.method) {
            case 'getCapabilities':
              return <String, Object?>{
                'platform': 'test',
                'supportsSystemShareSheet': true,
                'supportsFileSharing': true,
                'supportsMultipleFiles': true,
                'supportsMemoryBytesSharing': true,
                'supportsTargetedServices': true,
                'supportsAnchorPopover': false,
                'supportsExcludedActivities': true,
                'supportsChosenTargetCallback': true,
                'availableServices': <String>[
                  'systemSheet',
                  'systemClipboard',
                  'mail',
                ],
              };
            case 'canShare':
              return true;
            case 'share':
              return <String, Object?>{
                'status': 'success',
                'selectedActivityType': 'test.mock',
                'message': 'Mock share succeeded.',
              };
            case 'cleanupTempFiles':
              return 2;
            default:
              return null;
          }
        });
    await Wire.resetAsync(clearPermanent: true);
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await Wire.resetAsync(clearPermanent: true);
  });

  testWidgets(
    'Verify XueHuaShareExampleApp renders all 4 branches and history',
    (WidgetTester tester) async {
      await tester.pumpWidget(const XueHuaShareExampleApp());
      await tester.pumpAndSettle();

      // Branch 1: Text & Link
      expect(
        find.byKey(const ValueKey<String>('page_title_text')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('btn_share_text')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('btn_share_uri')),
        findsOneWidget,
      );

      // Switch to Branch 2: Files
      await tester.tap(find.text('文件分享').first);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('page_title_files')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('btn_pick_single_file')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('btn_share_memory')),
        findsOneWidget,
      );

      // Switch to Branch 3: Services & open sliding history sub-route
      await tester.tap(find.text('定向服务').first);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('page_title_services')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey<String>('btn_open_history')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('page_title_history')),
        findsOneWidget,
      );

      // Switch to Branch 4: Capabilities
      await tester.tap(find.text('平台能力').first);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('page_title_capabilities')),
        findsOneWidget,
      );
      expect(find.text('宿主平台：test'), findsOneWidget);
    },
  );
}
