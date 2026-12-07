import 'package:flutter/material.dart';

import '../models/browser_container.dart';
import '../theme.dart';

/// شريط الحاويات: رقاقة لكل حاوية (نقطة ملوّنة + الاسم)، زر إضافة، زر إدارة.
class ContainerBar extends StatelessWidget {
  const ContainerBar({
    super.key,
    required this.containers,
    required this.activeContainerId,
    required this.onSelect,
    required this.onAdd,
    required this.onManage,
  });

  final List<BrowserContainer> containers;
  final String activeContainerId;
  final void Function(String containerId) onSelect;
  final VoidCallback onAdd;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: SimbaColors.surface,
      padding: const EdgeInsetsDirectional.only(
        start: 8,
        end: 4,
        top: 6,
        bottom: 6,
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final container in containers)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ChoiceChip(
                        label: Text(container.name),
                        avatar: CircleAvatar(
                          backgroundColor: container.color,
                          radius: 6,
                        ),
                        selected: container.id == activeContainerId,
                        onSelected: (_) => onSelect(container.id),
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'حاوية جديدة',
            onPressed: onAdd,
          ),
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'إدارة الحاويات',
            onPressed: onManage,
          ),
        ],
      ),
    );
  }
}
