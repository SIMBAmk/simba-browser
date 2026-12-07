import 'package:flutter_test/flutter_test.dart';
import 'package:simba_browser/services/ad_blocker.dart';

void main() {
  group('isAdHost — مطابقة النطاقات', () {
    test('نطاقات إعلانات معروفة تتبلوكى', () {
      expect(AdBlocker.isAdHost('https://doubleclick.net/x'), isTrue);
      expect(
        AdBlocker.isAdHost('https://pagead2.googlesyndication.com/'),
        isTrue,
      );
      expect(AdBlocker.isAdHost('https://adsrvr.org/track'), isTrue);
      expect(AdBlocker.isAdHost('https://sub.taboola.com/'), isTrue);
      expect(
        AdBlocker.isAdHost('https://connect.facebook.net/en_US/fbevents.js'),
        isTrue,
      );
      expect(AdBlocker.isAdHost('https://google-analytics.com/g/collect'),
          isTrue);
    });

    test('مواقع عادية ما تتبلوكاش', () {
      expect(AdBlocker.isAdHost('https://www.google.com/search?q=x'),
          isFalse);
      expect(AdBlocker.isAdHost('https://facebook.com'), isFalse);
      expect(AdBlocker.isAdHost('https://en.wikipedia.org/wiki/X'), isFalse);
      expect(AdBlocker.isAdHost('https://example.com'), isFalse);
    });

    test('نطاقات شبيهة ما تتبلوكاش (لازم نقطة قبل النطاق)', () {
      // notdoubleclick.net ماشي doubleclick.net.
      expect(AdBlocker.isAdHost('https://notdoubleclick.net/'), isFalse);
      // نطاق فرعي من نطاق شرير — ماشي النطاق المحظور نفسو.
      expect(AdBlocker.isAdHost('https://doubleclick.net.evil.com/'),
          isFalse);
      expect(AdBlocker.isAdHost('https://myoutbrain.com/'), isFalse);
    });

    test('روابط مش صالحة ما تتبلوكاش', () {
      expect(AdBlocker.isAdHost(''), isFalse);
      expect(AdBlocker.isAdHost('not a url'), isFalse);
      expect(AdBlocker.isAdHost('simba://home'), isFalse);
    });
  });

  group('shouldBlockNavigation — القرار والعداد', () {
    test('إعلان يتبلوكى والعداد يزيد', () {
      final blocker = AdBlocker();
      expect(blocker.shouldBlockNavigation('https://doubleclick.net/'),
          isTrue);
      expect(blocker.blockedCount, 1);
      expect(blocker.shouldBlockNavigation('https://doubleclick.net/'),
          isTrue);
      expect(blocker.blockedCount, 2);
    });

    test('موقع عادي ما يتبلوكاش والعداد ما يزيدش', () {
      final blocker = AdBlocker();
      expect(blocker.shouldBlockNavigation('https://example.com'), isFalse);
      expect(blocker.blockedCount, 0);
    });

    test('المانع مطفي: حتى الإعلانات ما تتبلوكاش', () {
      final blocker = AdBlocker(enabled: false);
      expect(blocker.shouldBlockNavigation('https://doubleclick.net/'),
          isFalse);
      expect(blocker.blockedCount, 0);
      blocker.setEnabled(true);
      expect(blocker.shouldBlockNavigation('https://doubleclick.net/'),
          isTrue);
      expect(blocker.blockedCount, 1);
    });
  });
}
