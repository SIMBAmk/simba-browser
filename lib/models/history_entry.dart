/// سطر واحد في سجل التصفح — مربوط بحاوية معينة.
class HistoryEntry {
  HistoryEntry({
    required this.id,
    required this.title,
    required this.url,
    required this.containerId,
    DateTime? visitedAt,
  }) : visitedAt = visitedAt ?? DateTime.now();

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    return HistoryEntry(
      id: json['id'] as String,
      title: json['title'] as String,
      url: json['url'] as String,
      containerId: json['containerId'] as String,
      visitedAt:
          DateTime.fromMillisecondsSinceEpoch(json['visitedAt'] as int),
    );
  }

  final String id;
  final String title;
  final String url;
  final String containerId;
  final DateTime visitedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'url': url,
        'containerId': containerId,
        'visitedAt': visitedAt.millisecondsSinceEpoch,
      };
}
