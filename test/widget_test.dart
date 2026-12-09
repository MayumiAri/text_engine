import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:text_engine/main.dart';

void main() {
  testWidgets('EraGameApp renders title screen and transitions into MainHubScene', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const EraGameApp());
    await tester.pumpAndSettle();

    // 标题画面应展示游戏标题与开始按钮
    expect(find.text('星港纪事'), findsWidgets);
    expect(find.text('开始新旅程'), findsOneWidget);

    // 点击「开始新旅程」进入主场景
    await tester.tap(find.text('开始新旅程'));
    await tester.pumpAndSettle();

    // 侧边栏与主场景应显示主角与互动目标信息
    expect(find.textContaining('林砚'), findsWidgets);
    expect(find.textContaining('艾莉亚'), findsWidgets);
  });
}
