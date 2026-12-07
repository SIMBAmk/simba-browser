/// موقع محفوظ في المفضلة — مربوط بحاوية معينة.
class Bookmark {
  Bookmark({
    required this.id,
    required this.title,
    required this.url,
    required this.containerId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Bookmark.fromJson(Map<String, dynamic> json) {
    return Bookmark(
      id: json['id'] as String,
      title: json['title'] as String,
      url: json['url'] as String,
      containerId: json['containerId'] as String,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
    );
  }

  final String id;
  final String title;
  final String url;
  final String containerId;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'url': url,
        'containerId': containerId,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };
}
