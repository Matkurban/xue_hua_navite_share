import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';

import '../../services/share_app_service.dart';
import '../../widgets/section_card.dart';

/// Page displaying the host platform's [SharePlatformCapabilities] and available services.
class CapabilitiesPage extends StatelessWidget {
  const CapabilitiesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Wire.find<ShareAppService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '平台能力',
          key: ValueKey<String>('page_title_capabilities'),
        ),
        actions: [
          IconButton(
            key: const ValueKey<String>('btn_refresh_capabilities'),
            tooltip: '刷新平台能力',
            onPressed: service.loadCapabilities,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SignalBuilder(
        builder: (context) {
          final caps = service.capabilities.value;
          final loading = service.isLoadingCapabilities.value;

          if (loading && caps == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (caps == null) {
            return Center(
              child: FilledButton.icon(
                onPressed: service.loadCapabilities,
                icon: const Icon(Icons.refresh),
                label: const Text('重新获取平台能力'),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                title: '宿主平台：${caps.platform}',
                subtitle: '实时查询当前运行平台的原生分享特性支持矩阵。',
                child: Column(
                  children: [
                    _CapabilityRow(
                      label: '系统分享面板',
                      supported: caps.supportsSystemShareSheet,
                    ),
                    _CapabilityRow(
                      label: '本地文件分享',
                      supported: caps.supportsFileSharing,
                    ),
                    _CapabilityRow(
                      label: '多文件同时分享',
                      supported: caps.supportsMultipleFiles,
                    ),
                    _CapabilityRow(
                      label: '内存字节分享',
                      supported: caps.supportsMemoryBytesSharing,
                    ),
                    _CapabilityRow(
                      label: '定向服务调用',
                      supported: caps.supportsTargetedServices,
                    ),
                    _CapabilityRow(
                      label: '弹窗锚点定位',
                      supported: caps.supportsAnchorPopover,
                    ),
                    _CapabilityRow(
                      label: '排除活动类型',
                      supported: caps.supportsExcludedActivities,
                    ),
                    _CapabilityRow(
                      label: '目标选择回调',
                      supported: caps.supportsChosenTargetCallback,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: '可用服务列表',
                subtitle: '当前宿主平台声明支持的可用服务标识。',
                child: caps.availableServices.isEmpty
                    ? const Text('无可用服务')
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final item in caps.availableServices)
                            Chip(label: Text(item)),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CapabilityRow extends StatelessWidget {
  const _CapabilityRow({required this.label, required this.supported});

  final String label;
  final bool supported;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Icon(
        supported ? Icons.check_circle : Icons.remove_circle_outline,
        size: 20,
        color: supported
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
