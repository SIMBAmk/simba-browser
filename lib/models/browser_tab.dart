/// تبويب تصفح واحد داخل حاوية.
///
/// التبويب ما يخزّنش حالة WebView — الـ controller يعيش في واجهة
/// المستخدم (BrowserScreen) ويتربط بالتبويب عن طريق الـ id.
class BrowserTab {
  BrowserTab({
    required this.id,
    required this.containerId,
    this.url = homeUrl,
    this.title = 'تبويب جديد',
  });

  /// الصفحة الرئيسية الداخلية للتطبيق.
  static const String homeUrl = 'simba://home';

  final String id;
  final String containerId;
  String url;
  String title;

  bool get isHome => url == homeUrl;
}
