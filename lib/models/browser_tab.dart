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
    this.isPrivate = false,
  });

  /// الصفحة الرئيسية الداخلية للتطبيق.
  static const String homeUrl = 'simba://home';

  final String id;
  final String containerId;
  String url;
  String title;

  /// تبويب خاص: ما يتسجلش في السجل، وما يترجعش بعد إعادة التشغيل
  /// (التبويبات أصلاً ما تتحفظش — والخاص منها مستثنى صراحة).
  final bool isPrivate;

  bool get isHome => url == homeUrl;
}
