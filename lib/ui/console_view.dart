import 'package:material_ui/material_ui.dart';

import '../core/engine.dart';
import '../core/text_span.dart';

class ConsoleView extends StatefulWidget {
  final EraEngine engine;

  const ConsoleView({super.key, required this.engine});

  @override
  State<ConsoleView> createState() => _ConsoleViewState();
}

class _ConsoleViewState extends State<ConsoleView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.engine.buffer.addListener(_autoScroll);
  }

  @override
  void dispose() {
    widget.engine.buffer.removeListener(_autoScroll);
    _scrollController.dispose();
    _inputController.dispose();
    super.dispose();
  }

  void _autoScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _submitInput(String val) {
    if (val.trim().isEmpty) return;
    _inputController.clear();
    final parsed = int.tryParse(val.trim());
    widget.engine.sendInput(parsed ?? val.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF121212), // 经典黑底
      child: Column(
        children: [
          // 消息控制台区域
          Expanded(
            child: ListenableBuilder(
              listenable: widget.engine.buffer,
              builder: (context, _) {
                return SelectionArea(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: widget.engine.buffer.lineCount,
                    itemBuilder: (context, index) {
                      final line = widget.engine.buffer.lines[index];
                      return _buildLine(line);
                    },
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1, color: Colors.white24),
          // 底部通用输入行（支持手动键入编号回车，兼容经典键盘输入习惯）
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Text(
                  '> ',
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'monospace',
                    ),
                    decoration: const InputDecoration(
                      hintText: '输入指令编号或点击上方按钮...',
                      hintStyle: TextStyle(color: Colors.white38),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onSubmitted: _submitInput,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.greenAccent),
                  onPressed: () => _submitInput(_inputController.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLine(List<EngineSpan> line) {
    if (line.isEmpty) {
      return const SizedBox(height: 12); // 空行
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: line.map((span) => _buildSpan(span)).toList(),
      ),
    );
  }

  Widget _buildSpan(EngineSpan span) {
    const defaultStyle = TextStyle(
      color: Color(0xFFCCCCCC),
      fontFamily: 'monospace',
      fontSize: 14,
      height: 1.4,
    );

    if (span is PlainTextSpan) {
      return Text(
        span.text,
        style: span.style?.toTextStyle(fallback: defaultStyle) ?? defaultStyle,
      );
    } else if (span is ButtonSpan) {
      return InkWell(
        onTap: span.enabled ? () => widget.engine.sendInput(span.value) : null,
        hoverColor: Colors.white10,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: Colors.blueGrey.withValues(alpha: 0.15),
            border: Border.all(
              color: span.enabled ? Colors.blueGrey : Colors.black26,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            span.text,
            style:
                span.style?.toTextStyle(fallback: defaultStyle) ??
                defaultStyle.copyWith(color: Colors.lightBlueAccent),
          ),
        ),
      );
    } else if (span is BarSpan) {
      final ratio = span.max > 0
          ? (span.current / span.max).clamp(0.0, 1.0)
          : 0.0;
      final filledChars = (ratio * span.length).round();
      final emptyChars = span.length - filledChars;

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${span.label}: [', style: defaultStyle),
          Text(
            '*' * filledChars,
            style: defaultStyle.copyWith(
              color: span.filledColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '.' * emptyChars,
            style: defaultStyle.copyWith(color: span.emptyColor),
          ),
          Text(']', style: defaultStyle),
        ],
      );
    } else if (span is DividerSpan) {
      return Text(
        span.char * span.count,
        style: defaultStyle.copyWith(color: span.color ?? Colors.white30),
      );
    } else if (span is LineBreakSpan) {
      return const SizedBox(width: double.infinity);
    }

    return const SizedBox();
  }
}
