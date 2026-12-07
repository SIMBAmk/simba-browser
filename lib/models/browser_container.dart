import 'package:flutter/material.dart';

/// حاوية تصفح — على طريقة Firefox Multi-Account Containers.
///
/// كل حاوية عندها اسم ولون. الحاوية تعزل التبويبات والسجل والمفضلة.
/// تنبيه صادق: الكوكيز (تسجيل الدخول) ما تتعزلش في هاد النسخة، لأن
/// WebView تاع أندرويد عندها مخزن كوكيز واحد مشترك لكل التطبيق.
/// شوف README باش تفهم الحدود بالضبط.
class BrowserContainer {
  BrowserContainer({
    required this.id,
    required this.name,
    required this.color,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory BrowserContainer.fromJson(Map<String, dynamic> json) {
    return BrowserContainer(
      id: json['id'] as String,
      name: json['name'] as String,
      color: Color(json['color'] as int),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
    );
  }

  final String id;
  final String name;
  final Color color;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'color': color.toARGB32(),
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  BrowserContainer copyWith({String? name, Color? color}) =>
      BrowserContainer(
        id: id,
        name: name ?? this.name,
        color: color ?? this.color,
        createdAt: createdAt,
      );
}

/// لوحة ألوان الحاويات (8 ألوان كحد أقصى).
const List<Color> containerPalette = <Color>[
  Color(0xFFF59E0B), // ذهبي
  Color(0xFF2563EB), // أزرق
  Color(0xFF16A34A), // أخضر
  Color(0xFF7C3AED), // بنفسجي
  Color(0xFFEC4899), // وردي
  Color(0xFF0EA5A5), // تركوازي
  Color(0xFFEF4444), // أحمر
  Color(0xFFF97316), // برتقالي
];

/// الحاويات الأربع الافتراضية.
List<BrowserContainer> defaultContainers() {
  const names = <String>['شخصي', 'خدمة', 'تسوّق', 'تواصل'];
  final now = DateTime.now().millisecondsSinceEpoch;
  return List<BrowserContainer>.generate(
    4,
    (i) => BrowserContainer(
      id: 'container-$now-$i',
      name: names[i],
      color: containerPalette[i],
    ),
  );
}
