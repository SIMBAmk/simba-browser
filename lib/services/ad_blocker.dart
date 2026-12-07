/// مانع إعلانات وتتبع — الإصدار 1.
///
/// **صادق عن حدوده:** `webview_flutter` 4.14 ما عندهاش API لاعتراض
/// الموارد الفرعية (ما كاين حتى `shouldInterceptRequest`) — يعني ما
/// نقدروش نمنعو سكربتات وصور الإعلانات اللي تتحمل *داخل* صفحة، كيما
/// يدير Brave. اللي نقدر عليه بهاد الـ API:
/// * منع التنقلات (روابط، تحويلات، نوافذ) لمواقع إعلانات معروفة.
/// * إخفاء حاويات إعلانات شائعة في الصفحة بـ JavaScript (أفضل جهد).
///
/// أي واحد يضغط رابط لموقع إعلانات (أو صفحة تحوّلو ليه) يتبلوكى
/// ويتحسب في العداد. أما إعلان يتحمل كصورة أو سكربت داخل صفحة عادية
/// (مثلاً شريط إعلانات في موقع أخبار)، المانع ما يقدرش يمنع تحميلو —
/// يقدر غير يخفيه إذا طابق نمط معروف.
class AdBlocker {
  AdBlocker({this._enabled = true});

  bool _enabled;
  int blockedCount = 0;

  bool get enabled => _enabled;

  void setEnabled(bool value) {
    _enabled = value;
  }

  /// هل هاد الرابط تاع موقع إعلانات/تتبع معروف؟
  ///
  /// المطابقة على مستوى النطاق: النطاق نفسه أو أي نطاق فرعي منو.
  /// `doubleclick.net.evil.com` ما يتبلوكاش، و `notdoubleclick.net`
  /// ما يتبلوكاش — لازم النطاق ينتهي بالنطاق المحظور بعد نقطة.
  static bool isAdHost(String url) {
    final uri = Uri.tryParse(url);
    final host = uri?.host.toLowerCase();
    if (host == null || host.isEmpty) return false;
    for (final blocked in _blockedAdHosts) {
      if (host == blocked || host.endsWith('.$blocked')) return true;
    }
    return false;
  }

  /// هل لازم نمنع هاد التنقل؟ يزيد العداد إذا منع.
  bool shouldBlockNavigation(String url) {
    if (!_enabled) return false;
    if (!isAdHost(url)) return false;
    blockedCount++;
    return true;
  }

  /// سكربت تجميلي (أفضل جهد): يخفي حاويات إعلانات شائعة في الصفحة.
  /// يتنفذ بعد تحميل الصفحة. إذا فشل في صفحة، ما يأثرش على التصفح.
  static const String cosmeticFilterScript = '''
(function(){
  try{
    var style=document.createElement('style');
    style.textContent='[id^="google_ads"],[id*="taboola"],[id*="outbrain"],[class*="adsbygoogle"],[class*="advertisement"],[id^="ad-"]{display:none!important}';
    document.documentElement.appendChild(style);
    document.querySelectorAll('iframe').forEach(function(f){
      var src=f.getAttribute('src')||'';
      if(/doubleclick|googlesyndication|taboola|outbrain|adsrvr|adnxs|criteo/.test(src)){f.style.display='none';}
    });
  }catch(e){}
})();
''';
}

/// نطاقات إعلانات وتتبع معروفة (قائمة منسّقة، ماشي مخترعة).
///
/// معايير الاختيار: شبكات إعلانات (AdSense/DoubleClick، Taboola،
/// Outbrain، Criteo…)، وسطاء إعلانات (AppNexus، PubMatic، OpenX…)،
/// ومتتبعين تحليلات/بصمة (Google Analytics، Hotjar، Mixpanel…).
/// ما دخلناش نطاقات خدمات كاملة (مثلاً facebook.com أو google.com)
/// باش ما نبلوكيش المواقع نفسها — غير نطاقات التتبع الفرعية تاعها
/// (connect.facebook.net، ads-twitter.com…).
const Set<String> _blockedAdHosts = {
  // Google — إعلانات وتتبع.
  'doubleclick.net',
  'googlesyndication.com',
  'googleadservices.com',
  'adservice.google.com',
  'googletagservices.com',
  'googletagmanager.com',
  'google-analytics.com',
  'adsense.google.com',
  '2mdn.net',
  // شبكات إعلانات.
  'taboola.com',
  'outbrain.com',
  'criteo.com',
  'adsrvr.org',
  'adnxs.com',
  'moatads.com',
  'scorecardresearch.com',
  'quantserve.com',
  'amazon-adsystem.com',
  'advertising.com',
  'adform.net',
  'smartadserver.com',
  'pubmatic.com',
  'rubiconproject.com',
  'openx.net',
  'casalemedia.com',
  'mathtag.com',
  'bluekai.com',
  'demdex.net',
  'rlcdn.com',
  'krxd.net',
  'agkn.com',
  'adtech.de',
  'indexww.com',
  'exelator.com',
  'eyeota.net',
  'bidswitch.net',
  'doubleverify.com',
  'adsafeprotected.com',
  'integralads.com',
  // إعلانات منبثقة/مشبوهة.
  'adcash.com',
  'propellerads.com',
  'adsterra.com',
  'popads.net',
  'popcash.net',
  'mgid.com',
  'revcontent.com',
  'zergnet.com',
  'content.ad',
  // تحليلات وتتبع.
  'hotjar.com',
  'fullstory.com',
  'mixpanel.com',
  'amplitude.com',
  'segment.io',
  'addthis.com',
  'sharethis.com',
  // تتبع شبكات اجتماعية (نطاقات فرعية فقط).
  'connect.facebook.net',
  'facebook.net',
  'ads-twitter.com',
  'analytics.twitter.com',
  'px.ads.linkedin.com',
  'snap.licdn.com',
  'ads.pinterest.com',
  'ct.pinterest.com',
  'sc-static.net',
};
