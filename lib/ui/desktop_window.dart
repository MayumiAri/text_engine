import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import 'theme.dart';

Future<bool> configureWindowsFrame(String title) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) return false;

  try {
    await windowManager.ensureInitialized();
    await windowManager.waitUntilReadyToShow(
      WindowOptions(
        title: title,
        minimumSize: const Size(640, 460),
        backgroundColor: ConsolePalette.canvas,
      ),
    );
    // Win32 runner 会在 Flutter 首帧显示窗口。
    await windowManager.setTitleBarStyle(
      TitleBarStyle.hidden,
      windowButtonVisibility: false,
    );
    return true;
  } on MissingPluginException {
    return false;
  } on PlatformException catch (error) {
    debugPrint('Unable to configure the desktop window: ${error.message}');
    return false;
  }
}

class DesktopWindowFrame extends StatelessWidget {
  final String title;
  final Widget child;

  const DesktopWindowFrame(
      {super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration:
          const BoxDecoration(gradient: ConsolePalette.workspaceBackdrop),
      child: Column(
        children: [
          SizedBox(
            height: kWindowCaptionHeight,
            child: WindowCaption(
              backgroundColor: Colors.transparent,
              brightness: Brightness.dark,
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.auto_stories_outlined,
                    size: 15,
                    color: ConsolePalette.accent,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      color: ConsolePalette.textBody,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
