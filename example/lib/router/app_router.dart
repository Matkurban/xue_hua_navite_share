import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';

import '../pages/capabilities/capabilities_page.dart';
import '../pages/files/file_share_page.dart';
import '../pages/services/service_share_page.dart';
import '../pages/services/share_history_page.dart';
import '../pages/text_link/text_link_page.dart';
import 'app_shell.dart';

/// Builds the [AdaptiveRouter] with 4 focused branches and sliding child routes.
AdaptiveRouter createAppRouter() {
  return AdaptiveRouter(
    initialLocation: '/text',
    routes: [
      AdaptiveShellRoute(
        builder: (context, shell, child) =>
            AppShell(shell: shell, child: child),
        branches: [
          AdaptiveBranch(
            routes: [
              AdaptiveRoute(
                path: '/text',
                name: 'text',
                title: (_) => '文本与链接',
                builder: (context, state) => const TextLinkPage(),
              ),
            ],
          ),
          AdaptiveBranch(
            routes: [
              AdaptiveRoute(
                path: '/files',
                name: 'files',
                title: (_) => '文件分享',
                builder: (context, state) => const FileSharePage(),
              ),
            ],
          ),
          AdaptiveBranch(
            routes: [
              AdaptiveRoute(
                path: '/services',
                name: 'services',
                title: (_) => '定向服务',
                builder: (context, state) => const ServiceSharePage(),
                routes: [
                  AdaptiveRoute(
                    path: 'history',
                    name: 'services_history',
                    title: (_) => '分享记录',
                    builder: (context, state) => const ShareHistoryPage(),
                  ),
                ],
              ),
            ],
          ),
          AdaptiveBranch(
            routes: [
              AdaptiveRoute(
                path: '/capabilities',
                name: 'capabilities',
                title: (_) => '平台能力',
                builder: (context, state) => const CapabilitiesPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
