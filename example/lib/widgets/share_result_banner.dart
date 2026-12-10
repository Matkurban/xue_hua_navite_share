import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_navite_share/xue_hua_navite_share.dart';

import '../services/share_app_service.dart';

/// Displays the most recent [ShareResult] status, chosen target, and diagnostic message.
class ShareResultBanner extends StatelessWidget {
  const ShareResultBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Wire.find<ShareAppService>();
    final theme = Theme.of(context);

    return SignalBuilder(
      builder: (context) {
        final result = service.lastResult.value;
        if (result == null) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '尚未触发分享，点击下方任意按钮体验原生分享结果反馈。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final (IconData icon, Color containerColor, Color contentColor) =
            switch (result.status) {
              ShareResultStatus.success => (
                Icons.check_circle_outline,
                theme.colorScheme.primaryContainer,
                theme.colorScheme.onPrimaryContainer,
              ),
              ShareResultStatus.fallbackExecuted => (
                Icons.content_paste_go,
                theme.colorScheme.secondaryContainer,
                theme.colorScheme.onSecondaryContainer,
              ),
              ShareResultStatus.dismissed => (
                Icons.cancel_outlined,
                theme.colorScheme.surfaceContainerHigh,
                theme.colorScheme.onSurfaceVariant,
              ),
              ShareResultStatus.unavailable => (
                Icons.warning_amber_rounded,
                theme.colorScheme.tertiaryContainer,
                theme.colorScheme.onTertiaryContainer,
              ),
              ShareResultStatus.error => (
                Icons.error_outline,
                theme.colorScheme.errorContainer,
                theme.colorScheme.onErrorContainer,
              ),
            };

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: containerColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: contentColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '状态：${result.status.wireName}'
                      '${result.selectedActivityType != null ? ' · 目标：${result.selectedActivityType}' : ''}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: contentColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (result.message != null && result.message!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        result.message!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: contentColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
