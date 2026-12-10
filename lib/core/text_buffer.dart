import 'observable.dart';
import 'text_span.dart';

/// 终端视口语义滚动模式（由核心引擎驱动，Flutter 控制台按需精确对齐）。
enum ScrollMode {
  /// 定位到缓冲区最顶部（适用于清屏后的场景切换、标题页、移动列表等）。
  top,

  /// 将指定 [ScrollDirective.anchorLineIndex] 锚点行对齐至视口顶部留白处（适用于行动输出与选项回复）。
  anchor,

  /// 滚动到缓冲区最底部（适用于传统终端流式追踪模式）。
  bottom,
}

/// 终端缓冲区对外发布的最新滚动指令。
class ScrollDirective {
  final int revision;
  final ScrollMode mode;
  final int anchorLineIndex;

  const ScrollDirective({
    required this.revision,
    required this.mode,
    required this.anchorLineIndex,
  });
}

class TextBufferSnapshot {
  final List<List<EngineSpan>> _lines;

  const TextBufferSnapshot._(this._lines);
}

/// 文本缓冲区，管理控制台的所有输出行。
/// 支持最大行数裁剪、批量更新抑制频繁刷新、清行、语义阅读锚点与丰富 ERA 输出指令。
class TextBuffer with EngineObservable {
  final int maxLines;
  final List<List<EngineSpan>> _lines = <List<EngineSpan>>[<EngineSpan>[]];
  int _batchDepth = 0;
  bool _dirty = false;

  int _scrollRevision = 0;
  ScrollMode _scrollMode = ScrollMode.top;
  int _anchorLineIndex = 0;

  TextBuffer({this.maxLines = 600});

  int get lineCount => _lines.length;

  List<List<EngineSpan>> get lines =>
      List<List<EngineSpan>>.unmodifiable(_lines);

  TextBufferSnapshot capture() =>
      TextBufferSnapshot._(_lines.map(List<EngineSpan>.of).toList());

  void restore(TextBufferSnapshot snapshot, {bool reanchor = true}) {
    _lines
      ..clear()
      ..addAll(snapshot._lines.map(List<EngineSpan>.of));
    if (reanchor) {
      markAnchor();
    } else {
      _markDirty();
    }
  }

  /// 当前有效的语义滚动锚点指令（供 `ConsoleView` 精确对齐视口）。
  ScrollDirective get scrollDirective => ScrollDirective(
        revision: _scrollRevision,
        mode: _scrollMode,
        anchorLineIndex: _anchorLineIndex.clamp(
          0,
          _lines.isEmpty ? 0 : _lines.length - 1,
        ),
      );

  /// 在当前写入位置（或指定行）打上语义阅读锚点，通知视口将新输出开头对齐至屏幕上方。
  void markAnchor({int? lineIndex}) {
    final target = lineIndex ?? (_lines.isEmpty ? 0 : _lines.length - 1);
    _anchorLineIndex = target.clamp(0, _lines.isEmpty ? 0 : _lines.length - 1);
    _scrollMode = ScrollMode.anchor;
    _scrollRevision++;
    _markDirty();
  }

  /// 显式请求视口回到顶部（0.0）。
  void requestScrollTop() {
    _anchorLineIndex = 0;
    _scrollMode = ScrollMode.top;
    _scrollRevision++;
    _markDirty();
  }

  /// 显式请求视口滚动到最底部。
  void requestScrollBottom() {
    _scrollMode = ScrollMode.bottom;
    _scrollRevision++;
    _markDirty();
  }

  /// 批量写入文本，结束时仅触发一次 UI 刷新。
  void batch(void Function() action) {
    _batchDepth++;
    try {
      action();
    } finally {
      _batchDepth--;
      if (_batchDepth == 0 && _dirty) {
        _dirty = false;
        notifyListeners();
      }
    }
  }

  void _markDirty() {
    _trimIfNeeded();
    if (_batchDepth > 0) {
      _dirty = true;
    } else {
      notifyListeners();
    }
  }

  void _trimIfNeeded() {
    if (_lines.length > maxLines) {
      final overflow = _lines.length - maxLines;
      _lines.removeRange(0, overflow);
      _anchorLineIndex = (_anchorLineIndex - overflow).clamp(
        0,
        _lines.isEmpty ? 0 : _lines.length - 1,
      );
    }
  }

  /// 打印普通文本（不换行）
  void print(
    String text, {
    EngineColor? color,
    bool bold = false,
    bool italic = false,
    double? fontSize,
  }) {
    if (text.isEmpty) return;
    final style = TextSpanStyle(
      color: color,
      bold: bold,
      italic: italic,
      fontSize: fontSize,
    );
    final parts = text.split('\n');
    for (int i = 0; i < parts.length; i++) {
      if (parts[i].isNotEmpty) {
        _lines.last.add(PlainTextSpan(parts[i], style: style));
      }
      if (i < parts.length - 1) {
        _lines.add(<EngineSpan>[]);
      }
    }
    _markDirty();
  }

  /// 打印文本并换行 (PRINTL)
  void printL([
    String text = '',
    EngineColor? color,
    bool bold = false,
    bool italic = false,
  ]) {
    batch(() {
      if (text.isNotEmpty) {
        print(text, color: color, bold: bold, italic: italic);
      }
      lineBreak();
    });
  }

  /// 打印带颜色的文本 (PRINTC)
  void printC(String text, EngineColor color, {bool bold = false}) {
    print(text, color: color, bold: bold);
  }

  /// 打印场景/章节标题头
  void printHeader(String title, {String? subtitle, EngineColor? color}) {
    printBlock(HeadingSpan(title, subtitle: subtitle, color: color));
  }

  /// 独占一行的结构化内容。
  void printBlock(EngineSpan span) {
    batch(() {
      if (_lines.last.isNotEmpty) lineBreak();
      _lines.last.add(span);
      lineBreak();
    });
  }

  /// 打印结构化提示块
  void printCallout(
    String message, {
    String? title,
    CalloutTone tone = CalloutTone.info,
  }) {
    printBlock(CalloutSpan(title: title, message: message, tone: tone));
  }

  /// 打印可点击按钮 (PRINTBUTTON)
  void printButton(
    String text,
    dynamic value, {
    EngineColor? color = EngineColor.accent,
    bool bold = false,
    bool enabled = true,
    String? tooltip,
  }) {
    _lines.last.add(
      ButtonSpan(
        text: text,
        value: value,
        style: TextSpanStyle(
          color: enabled ? color : EngineColor.muted,
          bold: bold,
        ),
        enabled: enabled,
        tooltip: tooltip,
      ),
    );
    _markDirty();
  }

  /// 打印按钮并换行 (PRINTBUTTONL)
  void printButtonL(
    String text,
    dynamic value, {
    EngineColor? color = EngineColor.accent,
    bool bold = false,
    bool enabled = true,
    String? tooltip,
  }) {
    batch(() {
      printButton(
        text,
        value,
        color: color,
        bold: bold,
        enabled: enabled,
        tooltip: tooltip,
      );
      lineBreak();
    });
  }

  /// 打印条状进度条 (BARL)
  void printBarL({
    required String label,
    required num current,
    required num max,
    int length = 16,
    EngineColor filledColor = EngineColor.emerald,
    bool showValues = true,
  }) {
    batch(() {
      _lines.last.add(
        BarSpan(
          label: label,
          current: current,
          max: max,
          length: length,
          filledColor: filledColor,
          showValues: showValues,
        ),
      );
      lineBreak();
    });
  }

  /// 打印分割线 (DRAWLINE)
  void drawLine({
    String char = '─',
    int count = 48,
    EngineColor? color,
    String? title,
  }) {
    batch(() {
      if (_lines.last.isNotEmpty) {
        lineBreak();
      }
      _lines.last.add(
        DividerSpan(
          char: char,
          count: count,
          color: color ?? EngineColor.divider,
          title: title,
        ),
      );
      lineBreak();
    });
  }

  /// 强制换行
  void lineBreak() {
    _lines.add(<EngineSpan>[]);
    _markDirty();
  }

  /// 删除末尾指定行数 (CLEARLINE)
  void clearLine([int count = 1]) {
    if (count <= 0) return;
    final removable = count.clamp(0, _lines.length - 1);
    if (removable > 0) {
      _lines.removeRange(_lines.length - removable, _lines.length);
    } else if (_lines.isNotEmpty) {
      _lines.last.clear();
    }
    _markDirty();
  }

  /// 清屏 (REDRAW / CLEAR)，自动将阅读锚点重置至顶部
  void clear() {
    _lines.clear();
    _lines.add(<EngineSpan>[]);
    _anchorLineIndex = 0;
    _scrollMode = ScrollMode.top;
    _scrollRevision++;
    _markDirty();
  }

  /// 导出纯文本日志（便于调试与测试断言）
  String toPlainText() {
    final buf = StringBuffer();
    for (final line in _lines) {
      for (final span in line) {
        if (span is PlainTextSpan) {
          buf.write(span.text);
        } else if (span is DialogueSpan) {
          buf.write('「${span.speaker}」 ${span.text}');
        } else if (span is HeadingSpan) {
          buf.writeln('════════');
          buf.write(span.title);
          final subtitle = span.subtitle;
          if (subtitle != null && subtitle.isNotEmpty) {
            buf.write('  ·  $subtitle');
          }
          buf.write('\n────────');
        } else if (span is ChoiceSpan) {
          buf.write('[${span.index}] ${span.label}');
        } else if (span is ButtonSpan) {
          buf.write(span.text);
        } else if (span is BarSpan) {
          buf.write('${span.label} [${span.current}/${span.max}]');
        } else if (span is CalloutSpan) {
          if (span.title != null) buf.write('[${span.title}] ');
          buf.write(span.message);
        } else if (span is DividerSpan) {
          buf.write(span.title ?? (span.char * 8));
        }
      }
      buf.writeln();
    }
    return buf.toString();
  }
}
