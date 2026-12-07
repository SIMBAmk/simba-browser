import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simba_browser/models/browser_container.dart';
import 'package:simba_browser/widgets/address_bar.dart';
import 'package:simba_browser/widgets/container_bar.dart';
import 'package:simba_browser/widgets/container_pill.dart';

void main() {
  testWidgets('شريط الحاويات يعرض الأسماء ويستدعي الاختيار',
      (tester) async {
    final containers = defaultContainers();
    String? selected;
    var addPressed = false;
    var managePressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: ContainerBar(
              containers: containers,
              activeContainerId: containers.first.id,
              onSelect: (id) => selected = id,
              onAdd: () => addPressed = true,
              onManage: () => managePressed = true,
            ),
          ),
        ),
      ),
    );

    // الأسماء الأربعة باينة.
    for (final container in containers) {
      expect(find.text(container.name), findsOneWidget);
    }
    // الضغط على حاوية يختارها.
    await tester.tap(find.text('خدمة'));
    expect(selected, containers[1].id);

    // زر الإضافة وزر الإدارة.
    await tester.tap(find.byIcon(Icons.add));
    expect(addPressed, isTrue);
    await tester.tap(find.byIcon(Icons.tune));
    expect(managePressed, isTrue);
  });

  testWidgets('رقاقات الحاويات تبان كاملة بلا قصّ في عرض هاتف',
      (tester) async {
    // شاشة هاتف ضيقة (390px): الرقاقات لازم تبان كاملة وما يطلع
    // حتى خطأ تجاوز (overflow) — هادا كان يصير مع ChoiceChip في الويب.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final containers = defaultContainers();
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: ContainerBar(
              containers: containers,
              activeContainerId: containers.first.id,
              onSelect: (_) {},
              onAdd: () {},
              onManage: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    for (final container in containers) {
      expect(find.text(container.name), findsOneWidget);
    }

    // كل حاوية قابلة للوصول: نمرّر الشريط حتى تبان كاملة داخل
    // حدود الشاشة (390px). الشريط قابل للتمرير أفقياً، فالحاوية
    // الرابعة (تواصل) تبان مقصوصة في البداية — لازم التمرير يجيبها.
    for (final container in containers) {
      await tester.scrollUntilVisible(
        find.text(container.name),
        80,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final rect = tester.getRect(find.text(container.name));
      expect(rect.left, greaterThanOrEqualTo(0),
          reason: '${container.name} مقصوصة من اليسار');
      expect(rect.right, lessThanOrEqualTo(390),
          reason: '${container.name} مقصوصة من اليمين');
    }

    // رقاقة باسم طويل تبان كاملة برضه.
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(
              child: ContainerPill(
                name: 'الحاوية: تسوّق',
                color: Colors.green,
                selected: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('الحاوية: تسوّق'), findsOneWidget);
  });

  testWidgets('شريط العنوان يبعث النص عند الإدخال', (tester) async {
    final controller = TextEditingController();
    final focusNode = FocusNode();
    String? submitted;
    addTearDown(() {
      controller.dispose();
      focusNode.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddressBar(
            controller: controller,
            focusNode: focusNode,
            onSubmitted: (value) => submitted = value,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'example.com');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    expect(submitted, 'example.com');
  });
}
