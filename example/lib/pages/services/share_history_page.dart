import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';

import '../../services/share_app_service.dart';

/// Child route (`/services/history`) displaying recent share results in a sliding pane.
class ShareHistoryPage extends StatelessWidget {
  const ShareHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Wire.find<ShareAppService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('分享记录', key: ValueKey<String>('page_title_history')),
        actions: [
          IconButton(
            tooltip: '清空记录',
            onPressed: service.clearHistory,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SignalBuilder(
        builder: (context) {
          final entries = service.history;
          if (entries.isEmpty) {
            return Center(
              child: Text(
                '暂无分享记录',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) => _HistoryTile(entry: entries[index]),
          );
        },
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final ShareHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeStr =
        '${entry.timestamp.hour.toString().padLeft(2, '0')}:'
        '${entry.timestamp.minute.toString().padLeft(2, '0')}:'
        '${entry.timestamp.second.toString().padLeft(2, '0')}';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        title: Text('${entry.action} · ${entry.result.status.wireName}'),
        subtitle: Text(
          entry.result.message ??
              entry.result.selectedActivityType ??
              '无附加说明',
        ),
        trailing: Text(
          timeStr,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
