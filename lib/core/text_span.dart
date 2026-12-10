/// 纯 Dart 引擎颜色与富文本片段定义（不依赖 Flutter Material）。
class EngineColor {
  final int argb;

  const EngineColor(this.argb);

  /// 语义调色板（冷调深灰现代控制台主题）
  static const EngineColor defaultText = EngineColor(0xFFD6DCE8);
  static const EngineColor brightText = EngineColor(0xFFF1F5F9);
  static const EngineColor muted = EngineColor(0xFF7D8799);
  static const EngineColor divider = EngineColor(0xFF31394A);
  static const EngineColor accent = EngineColor(0xFF2DD4BF);
  static const EngineColor emerald = EngineColor(0xFF34D399);
  static const EngineColor amber = EngineColor(0xFFF59E0B);
  static const EngineColor rose = EngineColor(0xFFF472B6);
  static const EngineColor crimson = EngineColor(0xFFF87171);
  static const EngineColor sky = EngineColor(0xFF38BDF8);
  static const EngineColor violet = EngineColor(0xFFA78BFA);
  static const EngineColor barEmpty = EngineColor(0xFF2B3240);

  /// 从语义名或 Hex 字符串（如 `#2DD4BF` / `amber`）解析颜色。
  static EngineColor? parse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final key = raw.trim().toLowerCase();
    switch (key) {
      case 'default':
      case 'text':
        return defaultText;
      case 'bright':
      case 'white':
        return brightText;
      case 'muted':
      case 'grey':
      case 'gray':
        return muted;
      case 'divider':
        return divider;
      case 'accent':
      case 'teal':
      case 'cyan':
        return accent;
      case 'emerald':
      case 'green':
      case 'success':
        return emerald;
      case 'amber':
      case 'yellow':
      case 'gold':
      case 'warning':
        return amber;
      case 'rose':
      case 'pink':
      case 'favor':
        return rose;
      case 'crimson':
      case 'red':
      case 'danger':
      case 'error':
        return crimson;
      case 'sky':
      case 'blue':
      case 'info':
        return sky;
      case 'violet':
      case 'purple':
        return violet;
    }

    final normalized = key.startsWith('#') ? key.substring(1) : key;
    if (normalized.length == 6) {
      final parsed = int.tryParse('FF$normalized', radix: 16);
      if (parsed != null) return EngineColor(parsed);
    } else if (normalized.length == 8) {
      final parsed = int.tryParse(normalized, radix: 16);
      if (parsed != null) return EngineColor(parsed);
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is EngineColor && other.argb == argb;

  @override
  int get hashCode => argb.hashCode;
}

/// 文本片段样式定义
class TextSpanStyle {
  final EngineColor? color;
  final EngineColor? backgroundColor;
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
}

/// 提示框语义基调
enum CalloutTone { info, success, warning, danger, story }

/// 渲染片段基类
abstract class EngineSpan {
  const EngineSpan();
}

/// 普通文本片段
class PlainTextSpan extends EngineSpan {
  final String text;
  final TextSpanStyle? style;

  const PlainTextSpan(this.text, {this.style});
}

class DialogueSpan extends EngineSpan {
  final String speaker;
  final String text;
  final EngineColor? speakerColor;
  final EngineColor? color;
  final bool bold;

  const DialogueSpan({
    required this.speaker,
    required this.text,
    this.speakerColor,
    this.color,
    this.bold = false,
  });
}

class HeadingSpan extends EngineSpan {
  final String title;
  final String? subtitle;
  final EngineColor? color;

  const HeadingSpan(this.title, {this.subtitle, this.color});
}

class ChoiceSpan extends EngineSpan {
  final String label;
  final int index;
  final Object group;
  final EngineColor? color;

  const ChoiceSpan({
    required this.label,
    required this.index,
    required this.group,
    this.color,
  });
}

/// 可点击按钮片段（类似 ERA 中的 PRINTBUTTON / [0] 按钮）
class ButtonSpan extends EngineSpan {
  final String text;
  final dynamic value;
  final TextSpanStyle? style;
  final bool enabled;
  final String? tooltip;

  const ButtonSpan({
    required this.text,
    required this.value,
    this.style,
    this.enabled = true,
    this.tooltip,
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
  final EngineColor? color;
  final String? title;

  const DividerSpan({
    this.char = '─',
    this.count = 48,
    this.color,
    this.title,
  });
}

/// 进度条片段（类似 ERA 中的 BAR / BASE 条）
class BarSpan extends EngineSpan {
  final String label;
  final num current;
  final num max;
  final int length;
  final EngineColor filledColor;
  final EngineColor emptyColor;
  final bool showValues;

  const BarSpan({
    required this.label,
    required this.current,
    required this.max,
    this.length = 16,
    this.filledColor = EngineColor.emerald,
    this.emptyColor = EngineColor.barEmpty,
    this.showValues = true,
  });
}

/// 结构化提示/剧情摘要块
class CalloutSpan extends EngineSpan {
  final String? title;
  final String message;
  final CalloutTone tone;

  const CalloutSpan({
    this.title,
    required this.message,
    this.tone = CalloutTone.info,
  });
}
