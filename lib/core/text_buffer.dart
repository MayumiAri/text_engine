import 'package:material_ui/material_ui.dart';

import 'text_span.dart';

/// 文本缓冲区，管理控制台的所有输出行
class TextBuffer extends ChangeNotifier {
  final List<List<EngineSpan>> _lines = [[]];
  int get lineCount => _lines.length;
  List<List<EngineSpan>> get lines => List.unmodifiable(_lines);

  /// 打印普通文本（不换行）
  void print(String text, {Color? color, bool bold = false}) {
    if (text.isEmpty) return;
    final spans = _parsePlainText(text, color: color, bold: bold);
    _lines.last.addAll(spans);
    notifyListeners();
  }

  /// 打印文本并换行 (PRINTL)
  void printL([String text = '', Color? color, bool bold = false]) {
    if (text.isNotEmpty) {
      print(text, color: color, bold: bold);
    }
    lineBreak();
  }

  /// 打印带颜色的文本 (PRINTC)
  void printC(String text, Color color, {bool bold = false}) {
    print(text, color: color, bold: bold);
  }

  /// 打印可点击按钮 (PRINTBUTTON)
  void printButton(
    String text,
    dynamic value, {
    Color? color = Colors.lightBlueAccent,
    bool bold = false,
    bool enabled = true,
  }) {
    _lines.last.add(
      ButtonSpan(
        text: text,
        value: value,
        style: TextSpanStyle(color: enabled ? color : Colors.grey, bold: bold),
        enabled: enabled,
      ),
    );
    notifyListeners();
  }

  /// 打印按钮并换行 (PRINTBUTTONL)
  void printButtonL(
    String text,
    dynamic value, {
    Color? color = Colors.lightBlueAccent,
    bool bold = false,
    bool enabled = true,
  }) {
    printButton(text, value, color: color, bold: bold, enabled: enabled);
    lineBreak();
  }

  /// 打印条状进度条 (BARL)
  void printBarL({
    required String label,
    required num current,
    required num max,
    int length = 15,
    Color filledColor = Colors.greenAccent,
  }) {
    _lines.last.add(
      BarSpan(
        label: label,
        current: current,
        max: max,
        length: length,
        filledColor: filledColor,
      ),
    );
    lineBreak();
  }

  /// 打印分割线 (DRAWLINE)
  void drawLine({String char = '―', int count = 48, Color? color}) {
    _lines.last.add(
      DividerSpan(char: char, count: count, color: color ?? Colors.white30),
    );
    lineBreak();
  }

  /// 强制换行
  void lineBreak() {
    _lines.add([]);
    notifyListeners();
  }

  /// 清屏 (CLEARLINE / REDRAW)
  void clear() {
    _lines.clear();
    _lines.add([]);
    notifyListeners();
  }

  List<EngineSpan> _parsePlainText(
    String text, {
    Color? color,
    bool bold = false,
  }) {
    final style = TextSpanStyle(color: color, bold: bold);
    final parts = text.split('\n');
    final result = <EngineSpan>[];
    for (int i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        result.add(PlainTextSpan(parts[i], style: style));
      }
      if (i < parts.length - 1) {
        result.add(const LineBreakSpan());
      }
    }
    return result;
  }
}
