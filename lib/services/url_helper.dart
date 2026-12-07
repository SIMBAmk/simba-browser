/// يحوّل نص شريط العنوان إلى رابط:
///
/// * رابط كامل (http/https) يبقى كما هو.
/// * نطاق بلا مخطط (مثال: example.com) يأخذ https.
/// * أي نص آخر (كلمات بحث، كلمة بلا نقطة) يروح لبحث Google.
String resolveInput(String input) {
  final text = input.trim();
  if (text.isEmpty) return 'https://www.google.com';
  if (text.startsWith('http://') || text.startsWith('https://')) {
    return text;
  }
  // فيه فراغات أو بلا نقطة = كلمات بحث، مش رابط.
  if (text.contains(' ') || !text.contains('.')) {
    return 'https://www.google.com/search?q=${Uri.encodeQueryComponent(text)}';
  }
  return 'https://$text';
}

/// عنوان قصير للعرض في التبويبات والسجل.
String displayTitleForUrl(String url) {
  if (url == 'simba://home') return 'الرئيسية';
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return url;
  return uri.host;
}
