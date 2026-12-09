import 'package:material_ui/material_ui.dart';

/// 文本片段样式定义
class TextSpanStyle {
  final Color? color;
  final Color? backgroundColor;
  final bool bold;
  final bool italic;
  final double? fontSize;

  const TextSpanStyle({
    this.color,
    this.backgroundColor,
    this.bold = false,
    this.italic = false,
    this.fontSize,
  });

  TextStyle toTextStyle({TextStyle? fallback}) {
    return (fallback ?? const TextStyle()).copyWith(
      color: color,
      backgroundColor: backgroundColor,
      fontWeight: bold ? FontWeight.bold : null,
      fontStyle: italic ? FontStyle.italic : null,
      fontSize: fontSize,
    );
  }
}

/// 渲染片段类型
abstract class EngineSpan {
  const EngineSpan();
}

/// 普通文本片段
class PlainTextSpan extends EngineSpan {
  final String text;
  final TextSpanStyle? style;

  const PlainTextSpan(this.text, {this.style});
}

/// 可点击按钮片段（类似 ERA 中的 PRINTBUTTON / [0] 按钮）
class ButtonSpan extends EngineSpan {
  final String text;
  final dynamic value; // 可以是指令ID、选项数字、字符串
  final TextSpanStyle? style;
  final bool enabled;

  const ButtonSpan({
    required this.text,
    required this.value,
    this.style,
    this.enabled = true,
  });
}

/// 换行片段
class LineBreakSpan extends EngineSpan {
  const LineBreakSpan();
}

/// 分割线片段
class DividerSpan extends EngineSpan {
  final String char;
  final int count;
  final Color? color;

  const DividerSpan({this.char = '―', this.count = 40, this.color});
}

/// 进度条片段（类似 ERA 中的 BAR / BASE条）
class BarSpan extends EngineSpan {
  final String label;
  final num current;
  final num max;
  final int length;
  final Color filledColor;
  final Color emptyColor;

  const BarSpan({
    required this.label,
    required this.current,
    required this.max,
    this.length = 15,
    this.filledColor = Colors.greenAccent,
    this.emptyColor = Colors.white24,
  });
}
