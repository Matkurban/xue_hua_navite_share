import 'dart:convert';
import 'dart:typed_data';

import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_file_operations/xue_hua_file_operations.dart';
import 'package:xue_hua_navite_share/xue_hua_navite_share.dart';

import '../../services/share_app_service.dart';

/// Page controller integrating `xue_hua_file_operations` for picking local/Web
/// files and sharing them (or sample in-memory files) via `xue_hua_navite_share`.
class FileShareController extends WireController {
  late final ListSignal<PlatformFile> selectedFiles;
  late final FlutterSignal<bool> isPicking;
  late final FlutterSignal<String?> pickError;

  static final Uint8List _samplePngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );

  @override
  void onInit() {
    super.onInit();
    selectedFiles = createListSignal<PlatformFile>(<PlatformFile>[]);
    isPicking = createSignal<bool>(false);
    pickError = createSignal<String?>(null);
  }

  Future<void> pickSingleFile() async {
    isPicking.value = true;
    pickError.value = null;
    try {
      final file = await XueHuaFileOperations.instance.pickFile(
        dialogTitle: '选择要分享的单个文件',
      );
      if (file != null) {
        selectedFiles.add(file);
      }
    } on FileOperationsException catch (error) {
      pickError.value = '选择文件失败（${error.code.name}）：${error.message}';
    } catch (error) {
      pickError.value = '选择文件失败：$error';
    } finally {
      isPicking.value = false;
    }
  }

  Future<void> pickMultipleFiles() async {
    isPicking.value = true;
    pickError.value = null;
    try {
      final files = await XueHuaFileOperations.instance.pickFiles(
        dialogTitle: '选择要分享的多个文件',
      );
      if (files != null && files.isNotEmpty) {
        selectedFiles.addAll(files);
      }
    } on FileOperationsException catch (error) {
      pickError.value = '多选文件失败（${error.code.name}）：${error.message}';
    } catch (error) {
      pickError.value = '多选文件失败：$error';
    } finally {
      isPicking.value = false;
    }
  }

  void removeFileAt(int index) {
    if (index >= 0 && index < selectedFiles.length) {
      selectedFiles.removeAt(index);
    }
  }

  void clearFiles() {
    selectedFiles.clear();
    pickError.value = null;
  }

  Future<void> shareSelectedFiles(ShareAnchorRect? anchorRect) async {
    final service = Wire.find<ShareAppService>();
    if (selectedFiles.isEmpty) {
      service.recordResult(
        '分享已选文件',
        const ShareResult(
          status: ShareResultStatus.error,
          message: '请先选择至少一个文件。',
        ),
      );
      return;
    }

    final shareItems = <ShareItem>[];
    for (final file in selectedFiles) {
      final path = file.path;
      final bytes = file.bytes;
      if (path != null && path.isNotEmpty) {
        shareItems.add(ShareItem.file(path, fileName: file.name));
      } else if (bytes != null && bytes.isNotEmpty) {
        shareItems.add(ShareItem.memory(bytes: bytes, fileName: file.name));
      }
    }

    if (shareItems.isEmpty) {
      service.recordResult(
        '分享已选文件',
        const ShareResult(
          status: ShareResultStatus.error,
          message: '所选文件既无本地路径也无内存字节，无法分享。',
        ),
      );
      return;
    }

    try {
      final result = await service.plugin.share(
        ShareParams(
          items: shareItems,
          title: '分享已选文件（${shareItems.length} 个）',
          anchorRect: anchorRect,
        ),
      );
      service.recordResult('分享已选文件', result);
    } catch (error) {
      service.recordResult(
        '分享已选文件',
        ShareResult(
          status: ShareResultStatus.error,
          message: '分享已选文件失败: $error',
        ),
      );
    }
  }

  Future<void> shareSampleMemoryFiles(ShareAnchorRect? anchorRect) async {
    final service = Wire.find<ShareAppService>();
    final jsonBytes = Uint8List.fromList(
      utf8.encode(
        jsonEncode(<String, Object>{
          'plugin': 'xue_hua_navite_share',
          'generatedAt': DateTime.now().toIso8601String(),
          'sample': true,
        }),
      ),
    );
    try {
      final result = await service.plugin.shareMemoryFiles(
        <ShareItem>[
          ShareItem.memory(
            bytes: jsonBytes,
            fileName: 'xue_hua_sample.json',
            mimeType: 'application/json',
          ),
          ShareItem.memory(
            bytes: _samplePngBytes,
            fileName: 'xue_hua_sample.png',
            mimeType: 'image/png',
          ),
        ],
        title: '内存示例文件（JSON + PNG）',
        anchorRect: anchorRect,
      );
      service.recordResult('分享内存示例文件', result);
    } catch (error) {
      service.recordResult(
        '分享内存示例文件',
        ShareResult(
          status: ShareResultStatus.error,
          message: '分享内存示例文件失败: $error',
        ),
      );
    }
  }

  Future<void> cleanupTempFiles() async {
    await Wire.find<ShareAppService>().cleanupTempFiles();
  }
}
