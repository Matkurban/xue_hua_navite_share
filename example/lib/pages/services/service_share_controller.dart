import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_navite_share/xue_hua_navite_share.dart';

import '../../services/share_app_service.dart';

/// Page controller for targeted service sharing, activity exclusions,
/// popover anchor edges, and `canShare()` probing.
class ServiceShareController extends WireController {
  late final FlutterSignal<ShareTargetService> targetService;
  late final FlutterSignal<SharePreferredEdge> preferredEdge;
  late final SetSignal<ShareActivityType> excludedTypes;
  late final FlutterSignal<bool> fallbackToClipboard;
  late final FlutterSignal<bool?> canShareResult;

  late final TextEditingController recipientsController;
  late final TextEditingController ccController;
  late final TextEditingController subjectController;
  late final TextEditingController bodyController;

  @override
  void onInit() {
    super.onInit();
    targetService = createSignal<ShareTargetService>(
      ShareTargetService.systemSheet,
    );
    preferredEdge = createSignal<SharePreferredEdge>(SharePreferredEdge.maxY);
    excludedTypes = createSetSignal<ShareActivityType>(<ShareActivityType>{});
    fallbackToClipboard = createSignal<bool>(true);
    canShareResult = createSignal<bool?>(null);

    recipientsController = TextEditingController(text: 'demo@example.com');
    ccController = TextEditingController();
    subjectController = TextEditingController(text: '定向服务分享测试');
    bodyController = TextEditingController(
      text: '通过 XueHua 原生分享插件定向发送到目标服务。',
    );
    autoDispose(recipientsController.dispose);
    autoDispose(ccController.dispose);
    autoDispose(subjectController.dispose);
    autoDispose(bodyController.dispose);
  }

  void toggleExcluded(ShareActivityType type) {
    if (excludedTypes.contains(type)) {
      excludedTypes.remove(type);
    } else {
      excludedTypes.add(type);
    }
  }

  ShareParams _buildParams({ShareAnchorRect? anchorRect}) {
    final text = bodyController.text.trim().isEmpty
        ? 'XueHua 定向分享测试'
        : bodyController.text.trim();
    return ShareParams(
      items: <ShareItem>[ShareItem.text(text)],
      text: text,
      subject: subjectController.text.trim().isEmpty
          ? null
          : subjectController.text.trim(),
      title: '定向分享',
      anchorRect: anchorRect,
      preferredEdge: preferredEdge.value,
      excludedActivityTypes: excludedTypes.toList(),
      targetService: targetService.value,
      emailRecipients: _splitAddresses(recipientsController.text),
      ccRecipients: _splitAddresses(ccController.text),
      fallbackToClipboard: fallbackToClipboard.value,
    );
  }

  Future<void> checkCanShare() async {
    final service = Wire.find<ShareAppService>();
    try {
      final supported = await service.plugin.canShare(_buildParams());
      canShareResult.value = supported;
    } catch (_) {
      canShareResult.value = false;
    }
  }

  Future<void> shareToTarget(ShareAnchorRect? anchorRect) async {
    final service = Wire.find<ShareAppService>();
    try {
      final result = await service.plugin.share(
        _buildParams(anchorRect: anchorRect),
      );
      service.recordResult('定向分享（${targetService.value.wireName}）', result);
    } catch (error) {
      service.recordResult(
        '定向分享（${targetService.value.wireName}）',
        ShareResult(
          status: ShareResultStatus.error,
          message: '定向分享失败: $error',
        ),
      );
    }
  }

  List<String> _splitAddresses(String raw) {
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}
