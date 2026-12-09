import 'package:material_ui/material_ui.dart';

import 'core/engine.dart';
import 'sample_game/sample_commands.dart';
import 'ui/console_view.dart';

void main() {
  runApp(const EraGameApp());
}

class EraGameApp extends StatelessWidget {
  const EraGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ERA Text Game Engine',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(
          primary: Colors.greenAccent,
          surface: Color(0xFF1E1E1E),
        ),
      ),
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
  late final EraEngine engine;

  @override
  void initState() {
    super.initState();
    engine = EraEngine();

    // 注册指令集
    engine.registerCommand(const ChatCommand());
    engine.registerCommand(const WorkCommand());
    engine.registerCommand(const RestCommand());
    engine.registerCommand(const f8fqCommand());

    // 引擎启动
    WidgetsBinding.instance.addPostFrameCallback((_) {
      engine.start();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ERA 引擎控制台',
          style: TextStyle(fontFamily: 'monospace'),
        ),
        backgroundColor: const Color(0xFF1E1E1E),
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '重置/刷新',
            onPressed: () => engine.start(),
          ),
        ],
      ),
      body: ConsoleView(engine: engine),
    );
  }
}
