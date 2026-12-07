import 'package:flutter_test/flutter_test.dart';
import 'package:simba_browser/models/bookmark.dart';
import 'package:simba_browser/models/browser_container.dart';
import 'package:simba_browser/models/history_entry.dart';
import 'package:simba_browser/services/storage_service.dart';
import 'package:simba_browser/state/browser_state.dart';

/// تخزين في الذاكرة للاختبارات (بدل SharedPreferences).
class MemoryBrowserStorage implements BrowserStorage {
  List<BrowserContainer>? containers;
  List<Bookmark>? bookmarks;
  List<HistoryEntry>? history;
  bool? adBlockEnabled;

  @override
  Future<List<BrowserContainer>?> loadContainers() async => containers;

  @override
  Future<void> saveContainers(List<BrowserContainer> value) async {
    containers = List.of(value);
  }

  @override
  Future<List<Bookmark>?> loadBookmarks() async => bookmarks;

  @override
  Future<void> saveBookmarks(List<Bookmark> value) async {
    bookmarks = List.of(value);
  }

  @override
  Future<List<HistoryEntry>?> loadHistory() async => history;

  @override
  Future<void> saveHistory(List<HistoryEntry> value) async {
    history = List.of(value);
  }

  @override
  Future<bool?> loadAdBlockEnabled() async => adBlockEnabled;

  @override
  Future<void> saveAdBlockEnabled(bool value) async {
    adBlockEnabled = value;
  }
}

void main() {
  late MemoryBrowserStorage storage;
  late BrowserState state;

  setUp(() async {
    storage = MemoryBrowserStorage();
    state = BrowserState(storage: storage);
    await state.load();
  });

  group('الحاويات', () {
    test('أول تشغيل: 4 حاويات افتراضية', () {
      expect(state.containers.length, 4);
      expect(
        state.containers.map((c) => c.name),
        ['شخصي', 'خدمة', 'تسوّق', 'تواصل'],
      );
    });

    test('الإضافة حتى 8، والتاسعة تترفض', () {
      for (var i = 0; i < 4; i++) {
        expect(state.addContainer('إضافية $i'), isNotNull);
      }
      expect(state.containers.length, 8);
      expect(state.addContainer('زيادة'), isNull);
      expect(state.containers.length, 8);
    });

    test('الحذف حتى 1، والأخيرة ما تتحذفش', () {
      while (state.containers.length > 1) {
        expect(state.removeContainer(state.containers.last.id), isTrue);
      }
      expect(state.containers.length, 1);
      expect(state.removeContainer(state.containers.first.id), isFalse);
      expect(state.containers.length, 1);
    });

    test('حذف حاوية يحذف تبويباتها ومفضلتها وسجلها', () async {
      final container = state.containers[1];
      state.setActiveContainer(container.id);
      state.newTab(url: 'https://example.com');
      state.toggleBookmarkForActiveTab();
      state.addHistory('Example', 'https://example.com');
      expect(state.bookmarksOfContainer(container.id).length, 1);
      expect(state.historyOfContainer(container.id).length, 1);

      expect(state.removeContainer(container.id), isTrue);
      expect(state.bookmarksOfContainer(container.id), isEmpty);
      expect(state.historyOfContainer(container.id), isEmpty);
      expect(state.tabsOfContainer(container.id), isEmpty);
    });

    test('تغيير الاسم', () {
      final id = state.containers.first.id;
      state.renameContainer(id, 'جديدة');
      expect(state.containers.first.name, 'جديدة');
      // اسم فارغ ما يتبدّلش.
      state.renameContainer(id, '   ');
      expect(state.containers.first.name, 'جديدة');
    });
  });

  group('التبويبات', () {
    test('كل حاوية عندها تبويب، والتبويبات منفصلة', () {
      final first = state.containers[0];
      final second = state.containers[1];
      state.setActiveContainer(first.id);
      state.newTab(url: 'https://one.com');
      state.setActiveContainer(second.id);
      state.newTab(url: 'https://two.com');

      expect(state.tabsOfContainer(first.id).length, 2);
      expect(state.tabsOfContainer(second.id).length, 2);
      expect(
        state.tabsOfContainer(first.id).map((t) => t.url),
        contains('https://one.com'),
      );
      expect(
        state.tabsOfContainer(second.id).map((t) => t.url),
        isNot(contains('https://one.com')),
      );
    });

    test('غلق آخر تبويب يخلق تبويب رئيسية جديد', () {
      final container = state.containers.first;
      final tabs = state.tabsOfContainer(container.id);
      expect(tabs.length, 1);
      state.closeTab(tabs.first.id);
      final after = state.tabsOfContainer(container.id);
      expect(after.length, 1);
      expect(after.first.isHome, isTrue);
    });

    test('التنقل في التبويب النشط يبدّل رابطه ويخرجو من الرئيسية', () {
      // هادا هو مسار _goTo خارج الويب: الرابط يتبدّل في التبويب
      // نفسه، والتبويب يبقى موجود (في الويب الفرع الآخر يفتح
      // الرابط في تبويب جديد وما يمسّش التبويب أبداً).
      expect(state.activeTab!.isHome, isTrue);
      state.navigateActiveTab('example.com');
      expect(state.activeTab!.url, 'https://example.com');
      expect(state.activeTab!.isHome, isFalse);
      state.navigateActiveTab('كلمات بحث');
      expect(
        state.activeTab!.url,
        'https://www.google.com/search?q=%D9%83%D9%84%D9%85%D8%A7%D8%AA+%D8%A8%D8%AD%D8%AB',
      );
    });
  });

  group('المفضلة والسجل', () {
    test('تبديل المفضلة للتبويب النشط', () {
      state.navigateActiveTab('https://example.com');
      expect(state.toggleBookmarkForActiveTab(), isTrue);
      expect(state.isBookmarked('https://example.com'), isTrue);
      expect(state.toggleBookmarkForActiveTab(), isFalse);
      expect(state.isBookmarked('https://example.com'), isFalse);
    });

    test('المفضلة معزولة لكل حاوية', () {
      state.navigateActiveTab('https://example.com');
      state.toggleBookmarkForActiveTab();
      final firstId = state.activeContainerId;
      state.setActiveContainer(state.containers[1].id);
      expect(state.isBookmarked('https://example.com'), isFalse);
      expect(state.bookmarksOfContainer(firstId).length, 1);
      expect(
        state.bookmarksOfContainer(state.containers[1].id),
        isEmpty,
      );
    });

    test('السجل ما يكرّرش نفس الرابط ورا بعض', () {
      state.addHistory('Example', 'https://example.com');
      state.addHistory('Example', 'https://example.com');
      expect(state.historyOfContainer(state.activeContainerId).length, 1);
    });

    test('مسح سجل حاوية ما يمسّش الحاويات الأخرى', () {
      final firstId = state.containers[0].id;
      final secondId = state.containers[1].id;
      state.addHistory('A', 'https://a.com');
      state.setActiveContainer(secondId);
      state.addHistory('B', 'https://b.com');
      state.clearHistory(containerId: secondId);
      expect(state.historyOfContainer(secondId), isEmpty);
      expect(state.historyOfContainer(firstId).length, 1);
    });
  });

  group('الحفظ والتحميل', () {
    test('الحاويات والمفضلة يتحفظو ويترجعو', () async {
      state.addContainer('حاويتي');
      state.navigateActiveTab('https://example.com');
      state.toggleBookmarkForActiveTab();
      // خلي الحفظ (fire-and-forget) يكمل.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final reloaded = BrowserState(storage: storage);
      await reloaded.load();
      expect(reloaded.containers.length, 5);
      expect(reloaded.containers.last.name, 'حاويتي');
      expect(reloaded.bookmarks.length, 1);
      expect(reloaded.bookmarks.first.url, 'https://example.com');
    });
  });

  group('مانع الإعلانات', () {
    test('مفعّل افتراضياً، والتبديل يتحفظ', () async {
      expect(state.adBlockEnabled, isTrue);
      await state.setAdBlockEnabled(false);
      expect(state.adBlockEnabled, isFalse);
      // خلي الحفظ يكمل.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final reloaded = BrowserState(storage: storage);
      await reloaded.load();
      expect(reloaded.adBlockEnabled, isFalse);
    });

    test('تنقل إعلانات يتبلوكى والعداد يزيد', () {
      expect(state.shouldBlockNavigation('https://doubleclick.net/'),
          isTrue);
      expect(state.blockedAdsCount, 1);
      expect(state.shouldBlockNavigation('https://example.com'), isFalse);
      expect(state.blockedAdsCount, 1);
    });

    test('المانع مطفي: ما يبلوكي والو', () async {
      await state.setAdBlockEnabled(false);
      expect(state.shouldBlockNavigation('https://doubleclick.net/'),
          isFalse);
      expect(state.blockedAdsCount, 0);
    });
  });

  group('الوضع الخاص', () {
    test('تبويب خاص: علمو صحيح وعنوانو "تبويب خاص"', () {
      final tab = state.newTab(isPrivate: true);
      expect(tab.isPrivate, isTrue);
      expect(tab.title, 'تبويب خاص');
      expect(state.hasPrivateTabs, isTrue);
      expect(state.newTab().isPrivate, isFalse);
    });

    test('تبويب خاص ما يسجّلش في السجل', () {
      state.newTab(isPrivate: true);
      state.addHistory('X', 'https://x.com', isPrivate: true);
      expect(state.historyOfContainer(state.activeContainerId), isEmpty);
      // العادي يسجّل.
      state.addHistory('Y', 'https://y.com');
      expect(state.historyOfContainer(state.activeContainerId).length, 1);
    });

    test('تبويب خاص ما يترجعش بعد إعادة التشغيل', () async {
      state.newTab(isPrivate: true);
      expect(state.hasPrivateTabs, isTrue);

      final reloaded = BrowserState(storage: storage);
      await reloaded.load();
      expect(reloaded.hasPrivateTabs, isFalse);
      for (final container in reloaded.containers) {
        expect(
          reloaded.tabsOfContainer(container.id).every((t) => !t.isPrivate),
          isTrue,
        );
      }
    });

    test('غلق آخر تبويب خاص يخلي hasPrivateTabs false', () {
      final tab = state.newTab(isPrivate: true);
      expect(state.hasPrivateTabs, isTrue);
      state.closeTab(tab.id);
      expect(state.hasPrivateTabs, isFalse);
    });
  });
}
