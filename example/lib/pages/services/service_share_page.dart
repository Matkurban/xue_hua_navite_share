import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';
import 'package:xue_hua_navite_share/xue_hua_navite_share.dart';

import '../../widgets/anchor_share_button.dart';
import '../../widgets/section_card.dart';
import '../../widgets/share_result_banner.dart';
import 'service_share_controller.dart';

/// Page for configuring and testing targeted share services, exclusions,
/// popover edges, and sliding into the share history sub-route.
class ServiceSharePage extends WireView<ServiceShareController> {
  const ServiceSharePage({super.key});

  static const _serviceOptions = <({ShareTargetService value, String label})>[
    (value: ShareTargetService.systemSheet, label: '系统面板'),
    (value: ShareTargetService.systemClipboard, label: '剪贴板'),
    (value: ShareTargetService.mail, label: '邮件'),
    (value: ShareTargetService.messages, label: '短信'),
    (value: ShareTargetService.airDrop, label: 'AirDrop'),
    (value: ShareTargetService.fileExplorer, label: '文件管理器'),
  ];

  static const _excludedOptions = <({ShareActivityType value, String label})>[
    (value: ShareActivityType.airDrop, label: 'AirDrop'),
    (value: ShareActivityType.mail, label: '邮件'),
    (value: ShareActivityType.message, label: '短信'),
    (value: ShareActivityType.copyToPasteboard, label: '复制'),
    (value: ShareActivityType.addToReadingList, label: '阅读列表'),
  ];

  @override
  ServiceShareController wire() => ServiceShareController();

  @override
  Widget build(BuildContext context) {
    final ctrl = controllerOf(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('定向服务', key: ValueKey<String>('page_title_services')),
        actions: [
          TextButton.icon(
            key: const ValueKey<String>('btn_open_history'),
            onPressed: () =>
                AdaptiveRouter.of(context).pushNamed('/services/history'),
            icon: const Icon(Icons.history, size: 18),
            label: const Text('查看分享记录'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const ShareResultBanner(),
          const SizedBox(height: 16),
          SectionCard(
            title: '目标服务与弹窗方向',
            subtitle: '选择特定目标服务、配置 iOS/macOS 排除项与锚点方向。',
            child: SignalBuilder(
              builder: (context) {
                final selected = ctrl.targetService.value;
                final edge = ctrl.preferredEdge.value;
                final excluded = ctrl.excludedTypes;
                final canShareVal = ctrl.canShareResult.value;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option in _serviceOptions)
                          ChoiceChip(
                            label: Text(option.label),
                            selected: selected == option.value,
                            onSelected: (_) =>
                                ctrl.targetService.value = option.value,
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<SharePreferredEdge>(
                      initialValue: edge,
                      decoration: const InputDecoration(
                        labelText: '弹窗锚点方向（macOS / iPadOS）',
                      ),
                      items: [
                        for (final e in SharePreferredEdge.values)
                          DropdownMenuItem<SharePreferredEdge>(
                            value: e,
                            child: Text(e.wireName),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          ctrl.preferredEdge.value = value;
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '排除活动类型（iOS / macOS）',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option in _excludedOptions)
                          FilterChip(
                            label: Text(option.label),
                            selected: excluded.contains(option.value),
                            onSelected: (_) => controllerOf(
                              context,
                              listen: false,
                            ).toggleExcluded(option.value),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('不可用时回退到剪贴板'),
                      value: ctrl.fallbackToClipboard.value,
                      onChanged: (value) =>
                          ctrl.fallbackToClipboard.value = value,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: ctrl.bodyController,
                      decoration: const InputDecoration(labelText: '分享正文'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: ctrl.subjectController,
                      decoration: const InputDecoration(labelText: '主题（可选）'),
                    ),
                    if (selected == ShareTargetService.mail) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: ctrl.recipientsController,
                        decoration: const InputDecoration(
                          labelText: '收件人（逗号分隔）',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: ctrl.ccController,
                        decoration: const InputDecoration(
                          labelText: '抄送 CC（逗号分隔，可选）',
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AnchorShareButton(
                          key: const ValueKey<String>('btn_share_service'),
                          label: '执行定向分享',
                          icon: Icons.send_outlined,
                          onPressed: (anchor) => controllerOf(
                            context,
                            listen: false,
                          ).shareToTarget(anchor),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey<String>('btn_check_can_share'),
                          onPressed: () => controllerOf(
                            context,
                            listen: false,
                          ).checkCanShare(),
                          icon: const Icon(Icons.fact_check_outlined, size: 18),
                          label: Text(
                            canShareVal == null
                                ? '探测 canShare'
                                : 'canShare: ${canShareVal ? '支持' : '不支持'}',
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
