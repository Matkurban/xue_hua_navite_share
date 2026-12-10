import 'package:material_ui/material_ui.dart';
import 'package:signal_wire/signal_wire.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';

import 'app_theme.dart';
import 'router/app_router.dart';
import 'services/share_app_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Wire.put<ShareAppService>(ShareAppService());
  runApp(const XueHuaShareExampleApp());
}

/// Root widget for the `xue_hua_navite_share` example application.
class XueHuaShareExampleApp extends StatefulWidget {
  const XueHuaShareExampleApp({super.key});

  @override
  State<XueHuaShareExampleApp> createState() => _XueHuaShareExampleAppState();
}

class _XueHuaShareExampleAppState extends State<XueHuaShareExampleApp> {
  late final AdaptiveRouter _router;

  @override
  void initState() {
    super.initState();
    Wire.putIfAbsent<ShareAppService>(ShareAppService.new);
    _router = createAppRouter();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'XueHua 原生分享示例',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
