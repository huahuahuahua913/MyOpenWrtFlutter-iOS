import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openwrtapp/ui/theme.dart';
import 'package:openwrtapp/ui/widgets/glass.dart';
import 'package:openwrtapp/ui/widgets/glass_nav_bar.dart';

void main() {
  testWidgets('液态玻璃导航栏渲染并可切换', (tester) async {
    var index = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            extendBody: true,
            body: const Stack(
              children: [
                Positioned.fill(child: AuroraBackground()),
                Center(child: GlassCard(child: Text('概览卡片'))),
              ],
            ),
            bottomNavigationBar: GlassNavBar(
              index: index,
              onChanged: (i) => setState(() => index = i),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('概览'), findsOneWidget);
    expect(find.text('设备'), findsOneWidget);
    expect(find.text('设置'), findsOneWidget);
    expect(find.text('概览卡片'), findsOneWidget);

    await tester.tap(find.text('设备'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(index, 1);
    expect(tester.takeException(), isNull);
  });
}
