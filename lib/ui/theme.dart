import 'package:flutter/material.dart';

import '../core/text_span.dart';

/// 深色界面的表面、文字、品牌色与语义色。
class ConsolePalette {
  const ConsolePalette._();

  static const Color canvas = Color(0xFF1B1F29);
  static const Color panel = Color(0xFF232834);
  static const Color panelElevated = Color(0xFF2C3342);
  static const Color border = Color(0xFF3A4354);
  static const Color textPrimary = Color(0xFFF4F6FA);
  static const Color textBody = Color(0xFFDDE3EE);
  static const Color textMuted = Color(0xFFAAB4C6);
  static const Color accent = Color(0xFF9DC2FF);
  static const Color accentSurface = Color(0xFF2E466D);
  static const Color emerald = Color(0xFF34D399);
  static const Color amber = Color(0xFFF59E0B);
  static const Color rose = Color(0xFFF472B6);
  static const Color crimson = Color(0xFFF87171);
  static const Color sky = Color(0xFF38BDF8);
  static const Color violet = Color(0xFFA78BFA);

  static const workspaceBackdrop = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF354360), Color(0xFF262C3E), Color(0xFF1C2230)],
    stops: [0, 0.55, 1],
  );

  static Color fromEngineColor(EngineColor? color,
      {Color fallback = textBody}) {
    if (color == null) return fallback;
    if (color == EngineColor.accent) return accent;
    if (color == EngineColor.defaultText) return textBody;
    if (color == EngineColor.brightText) return textPrimary;
    if (color == EngineColor.muted) return textMuted;
    if (color == EngineColor.divider) return border;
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

  final controls = ButtonStyle(
    mouseCursor: _pointerCursor(),
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(6))),
    ),
    overlayColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.pressed)) return const Color(0x21FFFFFF);
      if (states.contains(WidgetState.hovered)) return const Color(0x12FFFFFF);
      return null;
    }),
    side: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.focused)
          ? const BorderSide(color: ConsolePalette.accent, width: 2)
          : null,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    fontFamilyFallback: const [
      'Segoe UI',
      'Microsoft YaHei UI',
      'Noto Sans CJK SC'
    ],
    scaffoldBackgroundColor: ConsolePalette.canvas,
    dividerColor: ConsolePalette.border,
    textButtonTheme: TextButtonThemeData(
      style: controls.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? null
              : ConsolePalette.textBody,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(style: controls),
    filledButtonTheme: FilledButtonThemeData(style: controls),
    elevatedButtonTheme: ElevatedButtonThemeData(style: controls),
    iconButtonTheme: IconButtonThemeData(style: controls),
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
