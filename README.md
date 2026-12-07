# SIMBA — متصفح بحاويات

**SIMBA** is a Flutter browser app with Firefox-style containers, built for Marvel.
Arabic (Darija) RTL interface. Package id: `com.marvel.simba`.

**SIMBA** هو متصفح Flutter بحاويات على طريقة فايرفوكس. الواجهة عربية (دارجة، RTL).

## المميزات | Features

- **تبويبات** (Tabs) — تبويب جديد، إغلاق، تبديل، كل تبويب يحتفظ بتاريخ تنقله.
- **شريط عنوان** — اكتب رابط أو كلمات بحث (البحث يروح لـ Google).
- **رجوع / تقدم / إعادة تحميل** (Back / Forward / Reload).
- **مفضلة** (Bookmarks) — حفظ وإدارة، مربوطة بالحاوية.
- **سجل** (History) — قائمة ومسح، مربوط بالحاوية.
- **حاويات** (Containers) — 4 افتراضية (شخصي، خدمة، تسوّق، تواصل)، إضافة حتى 8، حذف حتى 1. كل حاوية عندها اسم ولون يبان كشارة ملوّنة.
- **حفظ على الجهاز** — الحاويات والمفضلة والسجل يتحفظو بـ SharedPreferences.

## الحاويات: واش معزول وواش لا | Containers: what is and isn't isolated

صادقين معاك — هادي هي الحقيقة التقنية:

| الشيء | معزول لكل حاوية؟ |
|---|---|
| التبويبات | ✅ نعم |
| السجل | ✅ نعم |
| المفضلة | ✅ نعم |
| الكوكيز / تسجيل الدخول | ❌ **لا** — مشتركة بين كل الحاويات |

**علاش الكوكيز مش معزولة؟** في أندرويد، WebView عندها `CookieManager` واحد مشترك لكل التطبيق، وما كاين حتى API في `webview_flutter` يعطي كل حاوية مخزن كوكيز وحدها. يعني إذا سجّلتي دخول في موقع في حاوية، تبقاي مسجّلة فيه في الحاويات الأخرى.

ما حاولناش نتحايل على هادا بتبديل الكوكيز عند تبديل الحاوية، لأن هاد الحل يكسّر الجلسات (الكوكيز من نوع HttpOnly ما تتقراش من JavaScript) ويدّعي عزل ما هوش حقيقي.

**الخلاصة:** الحاويات في SIMBA تنظّم تصفحك (تبويبات + سجل + مفضلة منفصلة لكل حاوية)، بصح ما تفصلش تسجيلات الدخول. إذا بغيتي عزل كوكيز حقيقي، لازم محرك تصفح خاص (كيما Gecko تاع فايرفوكس)، وهادا خارج نطاق هاد التطبيق.

## حدود واضحة | Hard limits (by design)

- **بلا تبديل User-Agent، بلا تظاهر بجهاز آخر، بلا إخفاء بصمة.** هادا مقصود ومتفق عليه — التطبيق ما فيه حتى خيار من هاد النوع.

## التشغيل | Run

```bash
flutter pub get
flutter run            # على جهاز أندرويد أو محاكي
flutter build web      # نسخة الويب (للتحقق من التجميع)
flutter build apk      # يحتاج Android SDK + Java (ما كاينينش على هاد السيرفر)
flutter test           # الاختبارات
flutter analyze        # 0 أخطاء
```

## بنية المشروع | Structure

```
lib/
  main.dart                 # نقطة الدخول، واجهة عربية RTL
  theme.dart                # ألوان SIMBA (ذهبي على داكن)
  models/
    browser_container.dart  # الحاوية + اللوحة الافتراضية
    browser_tab.dart        # التبويب
    bookmark.dart           # المفضلة
    history_entry.dart      # سطر السجل
  services/
    url_helper.dart         # رابط أو بحث Google
    storage_service.dart    # حفظ SharedPreferences
  state/
    browser_state.dart      # الحالة: حاويات/تبويبات/مفضلة/سجل
  widgets/
    container_bar.dart      # شريط الحاويات
    address_bar.dart        # شريط العنوان
  screens/
    browser_screen.dart     # الشاشة الرئيسية + WebView
test/
  url_helper_test.dart
  browser_state_test.dart
  widgets_test.dart
```

## ملاحظة عن APK

بناء APK ما تجرّبش على هاد السيرفر (ما فيه Android SDK ولا Java). الكود جاهز للبناء على جهاز فيه Android Studio أو `flutter build apk` من سطر الأوامر.
