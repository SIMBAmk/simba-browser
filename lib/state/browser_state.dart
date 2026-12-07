import 'dart:async';

import 'package:flutter/material.dart';

import '../models/bookmark.dart';
import '../models/browser_container.dart';
import '../models/browser_tab.dart';
import '../models/history_entry.dart';
import '../services/ad_blocker.dart';
import '../services/storage_service.dart';
import '../services/url_helper.dart';

/// الحالة الكاملة للمتصفح: الحاويات، التبويبات، المفضلة، السجل.
///
/// هاد الكلاس منطق خالص (بلا WebView) باش يتختبر بسهولة.
/// الـ WebViewController يعيش في BrowserScreen ويتربط بالتبويب بالـ id.
///
/// حدود العزل (صادقة):
/// * معزول فعلاً لكل حاوية: التبويبات، السجل، المفضلة.
/// * غير معزول: الكوكيز / تسجيل الدخول — WebView تاع أندرويد عندها
///   مخزن كوكيز واحد مشترك لكل التطبيق، وما كاين حتى API في
///   webview_flutter يعطي كل حاوية مخزن وحدها.
class BrowserState extends ChangeNotifier {
  BrowserState({required this.storage});

  static const int maxContainers = 8;
  static const int minContainers = 1;
  static const int maxHistoryEntries = 200;

  final BrowserStorage storage;

  List<BrowserContainer> containers = <BrowserContainer>[];
  String activeContainerId = '';
  final List<BrowserTab> _tabs = <BrowserTab>[];
  final Map<String, String> _activeTabIdByContainer = <String, String>{};
  List<Bookmark> bookmarks = <Bookmark>[];
  List<HistoryEntry> history = <HistoryEntry>[];

  /// مانع الإعلانات (مفعّل افتراضياً) + عداد التنقلات المحظورة
  /// في هاد الجلسة (ما يتحفظش — العداد يتصفّر كي يتسكر التطبيق).
  final AdBlocker adBlocker = AdBlocker();

  bool get adBlockEnabled => adBlocker.enabled;
  int get blockedAdsCount => adBlocker.blockedCount;

  Future<void> setAdBlockEnabled(bool value) async {
    adBlocker.setEnabled(value);
    unawaited(storage.saveAdBlockEnabled(value));
    notifyListeners();
  }

  /// هل نمنع هاد التنقل لأنه إعلانات؟ يزيد العداد إذا منع.
  bool shouldBlockNavigation(String url) {
    final blocked = adBlocker.shouldBlockNavigation(url);
    if (blocked) notifyListeners();
    return blocked;
  }

  bool get hasPrivateTabs => _tabs.any((t) => t.isPrivate);

  int _idCounter = 0;
  String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  /// تحميل الحالة المحفوظة، أو إنشاء الحاويات الافتراضية في أول تشغيل.
  Future<void> load() async {
    final savedContainers = await storage.loadContainers();
    containers = (savedContainers == null || savedContainers.isEmpty)
        ? defaultContainers()
        : savedContainers;
    activeContainerId = containers.first.id;
    bookmarks = await storage.loadBookmarks() ?? <Bookmark>[];
    history = await storage.loadHistory() ?? <HistoryEntry>[];
    adBlocker.setEnabled(await storage.loadAdBlockEnabled() ?? true);
    // التبويبات ما تتحفظش أصلاً: كل تشغيل يبدا بتبويبات عادية
    // جديدة — والتبويبات الخاصة مستثناة صراحة من أي استرجاع.
    // كل حاوية لازم يكون عندها تبويب واحد على الأقل.
    for (final container in containers) {
      if (tabsOfContainer(container.id).isEmpty) {
        newTab(containerId: container.id);
      }
    }
    notifyListeners();
  }

  // ---------- الحاويات ----------

  BrowserContainer get activeContainer => containers.firstWhere(
        (c) => c.id == activeContainerId,
        orElse: () => containers.first,
      );

  /// إضافة حاوية جديدة (حتى 8). ترجع null إذا وصلنا للحد.
  BrowserContainer? addContainer(String name, {Color? color}) {
    if (containers.length >= maxContainers) return null;
    final trimmed = name.trim();
    final container = BrowserContainer(
      id: _newId('container'),
      name: trimmed.isEmpty ? 'حاوية ${containers.length + 1}' : trimmed,
      color: color ??
          containerPalette[containers.length % containerPalette.length],
    );
    containers.add(container);
    newTab(containerId: container.id);
    unawaited(_persistContainers());
    notifyListeners();
    return container;
  }

  /// حذف حاوية (ما نقدروش نحذفو الأخيرة). ترجع false إذا مستحيل.
  bool removeContainer(String id) {
    if (containers.length <= minContainers) return false;
    containers.removeWhere((c) => c.id == id);
    _tabs.removeWhere((t) => t.containerId == id);
    _activeTabIdByContainer.remove(id);
    // مفضلة وسجل الحاوية يتحذفو معاها (الكوكيز لا — مشتركة).
    bookmarks.removeWhere((b) => b.containerId == id);
    history.removeWhere((h) => h.containerId == id);
    if (activeContainerId == id) {
      activeContainerId = containers.first.id;
    }
    if (tabsOfContainer(activeContainerId).isEmpty) {
      newTab(containerId: activeContainerId);
    }
    unawaited(_persistContainers());
    unawaited(_persistBookmarks());
    unawaited(_persistHistory());
    notifyListeners();
    return true;
  }

  void renameContainer(String id, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final index = containers.indexWhere((c) => c.id == id);
    if (index == -1) return;
    containers[index] = containers[index].copyWith(name: trimmed);
    unawaited(_persistContainers());
    notifyListeners();
  }

  void setActiveContainer(String id) {
    if (!containers.any((c) => c.id == id)) return;
    activeContainerId = id;
    if (tabsOfContainer(id).isEmpty) {
      newTab(containerId: id);
    }
    notifyListeners();
  }

  // ---------- التبويبات ----------

  List<BrowserTab> tabsOfContainer(String containerId) =>
      _tabs.where((t) => t.containerId == containerId).toList();

  BrowserTab? get activeTab {
    final tabs = tabsOfContainer(activeContainerId);
    if (tabs.isEmpty) return null;
    final activeId = _activeTabIdByContainer[activeContainerId];
    return tabs.firstWhere(
      (t) => t.id == activeId,
      orElse: () => tabs.first,
    );
  }

  BrowserTab newTab({
    String? containerId,
    String url = BrowserTab.homeUrl,
    bool isPrivate = false,
  }) {
    final cid = containerId ?? activeContainerId;
    final tab = BrowserTab(
      id: _newId('tab'),
      containerId: cid,
      url: url,
      title: isPrivate ? 'تبويب خاص' : 'تبويب جديد',
      isPrivate: isPrivate,
    );
    _tabs.add(tab);
    _activeTabIdByContainer[cid] = tab.id;
    notifyListeners();
    return tab;
  }

  void setActiveTab(String tabId) {
    final tab = _tabs.firstWhere(
      (t) => t.id == tabId,
      orElse: () => _tabs.first,
    );
    _activeTabIdByContainer[tab.containerId] = tab.id;
    activeContainerId = tab.containerId;
    notifyListeners();
  }

  void closeTab(String tabId) {
    final tab = _tabs.firstWhere(
      (t) => t.id == tabId,
      orElse: () => _tabs.first,
    );
    final wasActive = _activeTabIdByContainer[tab.containerId] == tabId;
    _tabs.remove(tab);
    final remaining = tabsOfContainer(tab.containerId);
    if (remaining.isEmpty) {
      newTab(containerId: tab.containerId);
    } else if (wasActive) {
      _activeTabIdByContainer[tab.containerId] = remaining.last.id;
    }
    notifyListeners();
  }

  /// فتح رابط في التبويب النشط (النص يتحوّل لرابط أو بحث Google).
  void navigateActiveTab(String input) {
    final tab = activeTab;
    if (tab == null) return;
    final url = resolveInput(input);
    tab.url = url;
    tab.title = displayTitleForUrl(url);
    notifyListeners();
  }

  void updateTabUrl(String tabId, String url) {
    final tab = _tabs.firstWhere(
      (t) => t.id == tabId,
      orElse: () => _tabs.first,
    );
    if (tab.url == url) return;
    tab.url = url;
    notifyListeners();
  }

  void updateTabTitle(String tabId, String title) {
    final tab = _tabs.firstWhere(
      (t) => t.id == tabId,
      orElse: () => _tabs.first,
    );
    if (tab.title == title || title.isEmpty) return;
    tab.title = title;
    notifyListeners();
  }

  /// رجوع التبويب النشط للصفحة الرئيسية الداخلية.
  void goHomeForActiveTab() {
    final tab = activeTab;
    if (tab == null) return;
    tab.url = BrowserTab.homeUrl;
    tab.title = 'تبويب جديد';
    notifyListeners();
  }

  // ---------- المفضلة ----------

  bool isBookmarked(String url, {String? containerId}) {
    final cid = containerId ?? activeContainerId;
    return bookmarks.any((b) => b.url == url && b.containerId == cid);
  }

  List<Bookmark> bookmarksOfContainer(String containerId) =>
      bookmarks.where((b) => b.containerId == containerId).toList();

  /// تبديل حالة المفضلة للتبويب النشط. ترجع true إذا تحفظت.
  bool toggleBookmarkForActiveTab() {
    final tab = activeTab;
    if (tab == null || tab.isHome) return false;
    if (isBookmarked(tab.url)) {
      bookmarks.removeWhere(
        (b) => b.url == tab.url && b.containerId == activeContainerId,
      );
      unawaited(_persistBookmarks());
      notifyListeners();
      return false;
    }
    bookmarks.add(Bookmark(
      id: _newId('bookmark'),
      title: tab.title.isEmpty ? tab.url : tab.title,
      url: tab.url,
      containerId: activeContainerId,
    ));
    unawaited(_persistBookmarks());
    notifyListeners();
    return true;
  }

  void removeBookmark(String id) {
    bookmarks.removeWhere((b) => b.id == id);
    unawaited(_persistBookmarks());
    notifyListeners();
  }

  // ---------- السجل ----------

  List<HistoryEntry> historyOfContainer(String containerId) => history
      .where((h) => h.containerId == containerId)
      .toList();

  void addHistory(String title, String url, {bool isPrivate = false}) {
    // التبويب الخاص ما يسجّلش والو في السجل.
    if (isPrivate) return;
    if (url == BrowserTab.homeUrl) return;
    // ما نكرّرش نفس الرابط ورا بعض.
    if (history.isNotEmpty &&
        history.first.url == url &&
        history.first.containerId == activeContainerId) {
      return;
    }
    history.insert(
      0,
      HistoryEntry(
        id: _newId('history'),
        title: title.isEmpty ? displayTitleForUrl(url) : title,
        url: url,
        containerId: activeContainerId,
      ),
    );
    if (history.length > maxHistoryEntries) {
      history.removeRange(maxHistoryEntries, history.length);
    }
    unawaited(_persistHistory());
    notifyListeners();
  }

  void clearHistory({String? containerId}) {
    if (containerId == null) {
      history.clear();
    } else {
      history.removeWhere((h) => h.containerId == containerId);
    }
    unawaited(_persistHistory());
    notifyListeners();
  }

  // ---------- الحفظ ----------

  Future<void> _persistContainers() =>
      storage.saveContainers(containers);
  Future<void> _persistBookmarks() => storage.saveBookmarks(bookmarks);
  Future<void> _persistHistory() => storage.saveHistory(history);
}
