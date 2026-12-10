import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';

import '../../widgets/anchor_share_button.dart';
import '../../widgets/section_card.dart';
import '../../widgets/share_result_banner.dart';
import 'text_link_controller.dart';

/// Page for testing plain text and rich URL sharing.
class TextLinkPage extends WireView<TextLinkShareController> {
  const TextLinkPage({super.key});

  @override
  TextLinkShareController wire() => TextLinkShareController();

  @override
  Widget build(BuildContext context) {
    final ctrl = controllerOf(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('文本与链接', key: ValueKey<String>('page_title_text')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const ShareResultBanner(),
          const SizedBox(height: 16),
          SectionCard(
            title: '纯文本分享',
            subtitle: '输入文本、标题与主题，一键调用系统原生分享面板。',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: ctrl.textController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: '分享文本',
                    hintText: '输入要分享的正文内容',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl.titleController,
                  decoration: const InputDecoration(
                    labelText: '面板标题（可选）',
                    hintText: '用于系统弹窗或预览标题',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl.subjectController,
                  decoration: const InputDecoration(
                    labelText: '邮件/消息主题（可选）',
                    hintText: '用于邮件客户端主题行',
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AnchorShareButton(
                    key: const ValueKey<String>('btn_share_text'),
                    label: '一键分享文本',
                    icon: Icons.share_outlined,
                    onPressed: (anchor) =>
                        controllerOf(context, listen: false).shareText(anchor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: '链接分享',
            subtitle: '分享网页链接，可选附带缩略图用于 iOS 等平台富链接预览。',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: ctrl.urlController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: '分享链接（URL）',
                    hintText: 'https://example.com',
                  ),
                ),
                const SizedBox(height: 8),
                SignalBuilder(
                  builder: (context) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('附带预览缩略图'),
                    subtitle: const Text('为 iOS LPLinkMetadata 提供 1×1 PNG 预览图'),
                    value: ctrl.includeThumbnail.value,
                    onChanged: (value) => ctrl.includeThumbnail.value = value,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AnchorShareButton(
                    key: const ValueKey<String>('btn_share_uri'),
                    label: '一键分享链接',
                    icon: Icons.link_outlined,
                    onPressed: (anchor) =>
                        controllerOf(context, listen: false).shareUri(anchor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
