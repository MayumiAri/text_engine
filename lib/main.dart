import 'package:flutter/material.dart';

import 'core/era_core.dart';
import 'sample_game/chronicle_module.dart';
import 'ui/game_shell.dart';
import 'ui/theme.dart';

void main() {
  runApp(const EraGameApp());
}

class EraGameApp extends StatelessWidget {
  const EraGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '星港纪事 · ERA 文字游戏引擎',
      debugShowCheckedModeBanner: false,
      theme: buildConsoleTheme(),
      home: const MainGameScreen(),
    );
  }
}

class MainGameScreen extends StatefulWidget {
  const MainGameScreen({super.key});

  @override
  State<MainGameScreen> createState() => _MainGameScreenState();
}

class _MainGameScreenState extends State<MainGameScreen> {
  late final EraEngine _engine;

  @override
  void initState() {
    super.initState();
    _engine = EraEngine();

    // 注册混合扩展示范模组（JSON 数据包 + Dart 插件指令 + 生命周期钩子）
    _engine.registerModule(ChronicleGameModule());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _engine.start();
    });
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GameShell(engine: _engine);
  }
}
