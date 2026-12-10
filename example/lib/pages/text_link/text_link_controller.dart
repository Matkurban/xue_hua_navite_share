import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_navite_share/xue_hua_navite_share.dart';

import '../../services/share_app_service.dart';

/// Page controller for sharing plain text and rich URL links.
class TextLinkShareController extends WireController {
  late final TextEditingController textController;
  late final TextEditingController titleController;
  late final TextEditingController subjectController;
  late final TextEditingController urlController;
  late final FlutterSignal<bool> includeThumbnail;

  /// Valid 1x1 emerald green PNG used as a lightweight preview thumbnail.
  static final Uint8List _sampleThumbnailPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );

  @override
  void onInit() {
    super.onInit();
    textController = TextEditingController(
      text: '你好！这是一条来自 XueHua 原生分享插件的跨平台分享文本。',
    );
    titleController = TextEditingController(text: 'XueHua 原生分享示例');
    subjectController = TextEditingController(text: '跨平台分享测试主题');
    urlController = TextEditingController(
      text: 'https://github.com/Matkurban/xue_hua_navite_share',
    );
    autoDispose(textController.dispose);
    autoDispose(titleController.dispose);
    autoDispose(subjectController.dispose);
    autoDispose(urlController.dispose);
    includeThumbnail = createSignal<bool>(true);
  }

  Future<void> shareText(ShareAnchorRect? anchorRect) async {
    final service = Wire.find<ShareAppService>();
    final text = textController.text.trim();
    if (text.isEmpty) {
      service.recordResult(
        '分享文本',
        const ShareResult(
          status: ShareResultStatus.error,
          message: '请输入要分享的文本内容。',
        ),
      );
      return;
    }

    try {
      final result = await service.plugin.shareText(
        text,
        title: _nonEmptyOrNull(titleController.text),
        subject: _nonEmptyOrNull(subjectController.text),
        anchorRect: anchorRect,
      );
      service.recordResult('分享文本', result);
    } catch (error) {
      service.recordResult(
        '分享文本',
        ShareResult(
          status: ShareResultStatus.error,
          message: '文本分享失败: $error',
        ),
      );
    }
  }

  Future<void> shareUri(ShareAnchorRect? anchorRect) async {
    final service = Wire.find<ShareAppService>();
    final rawUrl = urlController.text.trim();
    final parsed = Uri.tryParse(rawUrl);
    if (rawUrl.isEmpty || parsed == null || !parsed.hasScheme) {
      service.recordResult(
        '分享链接',
        const ShareResult(
          status: ShareResultStatus.error,
          message: '请输入包含协议头（如 https://）的有效链接。',
        ),
      );
      return;
    }

    try {
      final result = await service.plugin.shareUri(
        parsed,
        title: _nonEmptyOrNull(titleController.text),
        subject: _nonEmptyOrNull(subjectController.text),
        message: _nonEmptyOrNull(textController.text),
        previewThumbnail: includeThumbnail.value ? _sampleThumbnailPng : null,
        anchorRect: anchorRect,
      );
      service.recordResult('分享链接', result);
    } catch (error) {
      service.recordResult(
        '分享链接',
        ShareResult(
          status: ShareResultStatus.error,
          message: '链接分享失败: $error',
        ),
      );
    }
  }

  String? _nonEmptyOrNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
