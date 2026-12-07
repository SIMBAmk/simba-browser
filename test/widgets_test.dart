import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simba_browser/models/browser_container.dart';
import 'package:simba_browser/widgets/address_bar.dart';
import 'package:simba_browser/widgets/container_bar.dart';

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
