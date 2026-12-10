import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_file_operations/xue_hua_file_operations.dart';

import '../../services/share_app_service.dart';
import '../../widgets/anchor_share_button.dart';
import '../../widgets/section_card.dart';
import '../../widgets/share_result_banner.dart';
import 'file_share_controller.dart';

/// Page for selecting local/Web files via `xue_hua_file_operations` and sharing
/// them or sample in-memory files.
class FileSharePage extends WireView<FileShareController> {
  const FileSharePage({super.key});

  @override
  FileShareController wire() => FileShareController();

  @override
  Widget build(BuildContext context) {
    final ctrl = controllerOf(context);
    final service = Wire.find<ShareAppService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('文件分享', key: ValueKey<String>('page_title_files')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const ShareResultBanner(),
          const SizedBox(height: 16),
          SectionCard(
            title: '选择本地文件分享',
            subtitle: '使用 xue_hua_file_operations 选择文件，原生平台走文件路径，Web 自动走内存字节。',
            trailing: SignalBuilder(
              builder: (context) => ctrl.selectedFiles.isEmpty
                  ? const SizedBox.shrink()
                  : TextButton(
                      onPressed: () =>
                          controllerOf(context, listen: false).clearFiles(),
                      child: const Text('清空'),
                    ),
            ),
            child: SignalBuilder(
              builder: (context) {
                final files = ctrl.selectedFiles;
                final picking = ctrl.isPicking.value;
                final errorMsg = ctrl.pickError.value;
                final theme = Theme.of(context);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          key: const ValueKey<String>('btn_pick_single_file'),
                          onPressed: picking
                              ? null
                              : () => controllerOf(
                                  context,
                                  listen: false,
                                ).pickSingleFile(),
                          icon: const Icon(Icons.insert_drive_file_outlined),
                          label: const Text('选择单个文件'),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey<String>('btn_pick_multi_files'),
                          onPressed: picking
                              ? null
                              : () => controllerOf(
                                  context,
                                  listen: false,
                                ).pickMultipleFiles(),
                          icon: const Icon(Icons.file_copy_outlined),
                          label: const Text('选择多个文件'),
                        ),
                      ],
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMsg,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (files.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '暂未选择文件，点击上方按钮添加文件。',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (var i = 0; i < files.length; i++)
                            _SelectedFileTile(
                              file: files[i],
                              onRemove: () => controllerOf(
                                context,
                                listen: false,
                              ).removeFileAt(i),
                            ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AnchorShareButton(
                        key: const ValueKey<String>('btn_share_selected_files'),
                        label: '分享已选文件（${files.length}）',
                        icon: Icons.ios_share_outlined,
                        enabled: files.isNotEmpty,
                        onPressed: (anchor) => controllerOf(
                          context,
                          listen: false,
                        ).shareSelectedFiles(anchor),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: '内存示例文件与缓存清理',
            subtitle: '无需预先落盘，直接分享内存中的 JSON 与 PNG 字节，并支持手动清理临时缓存。',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    AnchorShareButton(
                      key: const ValueKey<String>('btn_share_memory'),
                      label: '分享内存示例文件（JSON + PNG）',
                      icon: Icons.memory_outlined,
                      onPressed: (anchor) => controllerOf(
                        context,
                        listen: false,
                      ).shareSampleMemoryFiles(anchor),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey<String>('btn_cleanup_temp'),
                      onPressed: () => controllerOf(
                        context,
                        listen: false,
                      ).cleanupTempFiles(),
                      icon: const Icon(Icons.cleaning_services_outlined),
                      label: const Text('清理临时文件'),
                    ),
                  ],
                ),
                SignalBuilder(
                  builder: (context) {
                    final cleaned = service.lastCleanedCount.value;
                    if (cleaned == null) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        '最近一次清理数量：$cleaned 个文件',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedFileTile extends StatelessWidget {
  const _SelectedFileTile({required this.file, required this.onRemove});

  final PlatformFile file;
  final VoidCallback onRemove;

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final sourceMode = (file.path != null && file.path!.isNotEmpty)
        ? '本地路径'
        : '内存字节';
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.description_outlined),
      title: Text(
        file.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text('${_formatSize(file.size)} · $sourceMode'),
      trailing: IconButton(
        tooltip: '移除',
        onPressed: onRemove,
        icon: const Icon(Icons.close, size: 18),
      ),
    );
  }
}
