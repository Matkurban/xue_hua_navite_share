import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_navite_share/xue_hua_navite_share.dart';

/// Immutable record of a share operation shown in the history list.
class ShareHistoryEntry {
  const ShareHistoryEntry({
    required this.action,
    required this.result,
    required this.timestamp,
  });

  final String action;
  final ShareResult result;
  final DateTime timestamp;
}

/// Global [WireService] managing plugin capabilities, latest share result,
/// operation history, and temporary file cleanup state.
class ShareAppService extends WireService {
  final XueHuaNaviteShare plugin = XueHuaNaviteShare.instance;

  late final FlutterSignal<SharePlatformCapabilities?> capabilities;
  late final FlutterSignal<bool> isLoadingCapabilities;
  late final FlutterSignal<ShareResult?> lastResult;
  late final ListSignal<ShareHistoryEntry> history;
  late final FlutterSignal<int?> lastCleanedCount;

  @override
  void onInit() {
    super.onInit();
    capabilities = createSignal<SharePlatformCapabilities?>(null);
    isLoadingCapabilities = createSignal<bool>(false);
    lastResult = createSignal<ShareResult?>(null);
    history = createListSignal<ShareHistoryEntry>(<ShareHistoryEntry>[]);
    lastCleanedCount = createSignal<int?>(null);
    loadCapabilities();
  }

  Future<void> loadCapabilities() async {
    isLoadingCapabilities.value = true;
    try {
      capabilities.value = await plugin.getCapabilities();
    } catch (error) {
      recordResult(
        '查询平台能力',
        ShareResult(
          status: ShareResultStatus.error,
          message: '获取平台能力失败: $error',
        ),
      );
    } finally {
      isLoadingCapabilities.value = false;
    }
  }

  void recordResult(String action, ShareResult result) {
    lastResult.value = result;
    history.insert(
      0,
      ShareHistoryEntry(
        action: action,
        result: result,
        timestamp: DateTime.now(),
      ),
    );
    if (history.length > 50) {
      history.removeRange(50, history.length);
    }
  }

  void clearHistory() {
    history.clear();
    lastResult.value = null;
  }

  Future<int> cleanupTempFiles() async {
    try {
      final count = await plugin.cleanupTempFiles();
      lastCleanedCount.value = count;
      recordResult(
        '清理临时文件',
        ShareResult(
          status: ShareResultStatus.success,
          selectedActivityType: 'cleanupTempFiles',
          message: '已清理 $count 个临时分享文件。',
        ),
      );
      return count;
    } catch (error) {
      recordResult(
        '清理临时文件',
        ShareResult(
          status: ShareResultStatus.error,
          message: '清理临时文件失败: $error',
        ),
      );
      return 0;
    }
  }
}
