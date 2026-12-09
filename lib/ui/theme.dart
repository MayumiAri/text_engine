import 'package:flutter/material.dart';

import '../core/text_span.dart';

/// 现代暗色终端编辑室配色规范（60-30-10 比例：冷调深灰基底 + 极细边框 + 高意图青绿/琥珀强调）
class ConsolePalette {
  const ConsolePalette._();

  // 60% 主画布背景
  static const Color canvas = Color(0xFF111318);
  // 30% 结构表面与边框
  static const Color panel = Color(0xFF181C24);
  static const Color panelElevated = Color(0xFF1E2430);
  static const Color border = Color(0xFF272D3A);
  // 文字层级
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textBody = Color(0xFFD6DCE8);
  static const Color textMuted = Color(0xFF7D8799);
  // 10% 语义强调色
  static const Color accent = Color(0xFF2DD4BF);
  static const Color emerald = Color(0xFF34D399);
  static const Color amber = Color(0xFFF59E0B);
  static const Color rose = Color(0xFFF472B6);
  static const Color crimson = Color(0xFFF87171);
  static const Color sky = Color(0xFF38BDF8);
  static const Color violet = Color(0xFFA78BFA);

  static Color fromEngineColor(EngineColor? color, {Color fallback = textBody}) {
    if (color == null) return fallback;
    return Color(color.argb);
  }

  static Color calloutAccent(CalloutTone tone) {
    switch (tone) {
      case CalloutTone.success:
        return emerald;
      case CalloutTone.warning:
        return amber;
      case CalloutTone.danger:
        return crimson;
      case CalloutTone.story:
        return violet;
      case CalloutTone.info:
        return sky;
    }
  }

  static String calloutPrefix(CalloutTone tone) {
    switch (tone) {
      case CalloutTone.success:
        return '完成';
      case CalloutTone.warning:
        return '注意';
      case CalloutTone.danger:
        return '错误';
      case CalloutTone.story:
        return '事件';
      case CalloutTone.info:
        return '提示';
    }
  }
}

/// 统一的按钮悬停手型指针策略：可用状态显示点击手型，禁用状态退回默认指针。
WidgetStateProperty<MouseCursor?> _pointerCursor() {
  return WidgetStateProperty.resolveWith<MouseCursor?>(
    (states) => states.contains(WidgetState.disabled)
        ? SystemMouseCursors.basic
        : SystemMouseCursors.click,
  );
}

ThemeData buildConsoleTheme() {
  const colorScheme = ColorScheme.dark(
    primary: ConsolePalette.accent,
    secondary: ConsolePalette.amber,
    surface: ConsolePalette.panel,
    error: ConsolePalette.crimson,
    onPrimary: ConsolePalette.canvas,
    onSurface: ConsolePalette.textPrimary,
  );

  final cursorStyle = ButtonStyle(mouseCursor: _pointerCursor());

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: ConsolePalette.canvas,
    dividerColor: ConsolePalette.border,
    textButtonTheme: TextButtonThemeData(style: cursorStyle),
    outlinedButtonTheme: OutlinedButtonThemeData(style: cursorStyle),
    filledButtonTheme: FilledButtonThemeData(style: cursorStyle),
    elevatedButtonTheme: ElevatedButtonThemeData(style: cursorStyle),
    iconButtonTheme: IconButtonThemeData(style: cursorStyle),
    popupMenuTheme: PopupMenuThemeData(
      color: ConsolePalette.panelElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: ConsolePalette.border),
      ),
      textStyle: const TextStyle(
        color: ConsolePalette.textPrimary,
        fontSize: 13.5,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ConsolePalette.panel,
      foregroundColor: ConsolePalette.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: ConsolePalette.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: ConsolePalette.border),
      ),
    ),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(
        color: ConsolePalette.textBody,
        fontSize: 14,
        height: 1.55,
      ),
      titleMedium: TextStyle(
        color: ConsolePalette.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
    ),
  );
}
