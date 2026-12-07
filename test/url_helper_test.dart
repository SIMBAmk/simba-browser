import 'package:flutter_test/flutter_test.dart';
import 'package:simba_browser/services/url_helper.dart';

void main() {
  group('resolveInput', () {
    test('رابط كامل يبقى كما هو', () {
      expect(resolveInput('https://example.com'), 'https://example.com');
      expect(resolveInput('http://example.com/x'), 'http://example.com/x');
    });

    test('نطاق بلا مخطط يأخذ https', () {
      expect(resolveInput('example.com'), 'https://example.com');
      expect(resolveInput('  google.com  '), 'https://google.com');
    });

    test('كلمات بحث تروح لـ Google', () {
      expect(
        resolveInput('hello world'),
        'https://www.google.com/search?q=hello+world',
      );
    });

    test('كلمة واحدة بلا نقطة = بحث', () {
      expect(resolveInput('cats'), 'https://www.google.com/search?q=cats');
    });

    test('نص فارغ = صفحة Google', () {
      expect(resolveInput('  '), 'https://www.google.com');
    });
  });

  group('displayTitleForUrl', () {
    test('الصفحة الداخلية عنوانها الرئيسية', () {
      expect(displayTitleForUrl('simba://home'), 'الرئيسية');
    });

    test('يرجع النطاق من الرابط', () {
      expect(displayTitleForUrl('https://example.com/path'), 'example.com');
    });
  });
}
