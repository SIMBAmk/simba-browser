import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../models/browser_container.dart';
import '../models/browser_tab.dart';
import '../services/ad_blocker.dart';
import '../services/url_helper.dart';
import '../state/browser_state.dart';
import '../theme.dart';
import '../widgets/address_bar.dart';
import '../widgets/container_bar.dart';
import '../widgets/container_pill.dart';

/// الشاشة الرئيسية للمتصفح: حاويات + تبويبات + شريط عنوان + WebView.
///
/// الـ WebViewController يعيش هنا (خريطة tabId → controller) باش
/// التبويب يحتفظ بتاريخ التنقل تاعو كي نبدّلو بين التبويبات.
///
/// حدود العزل — تتقال بصراحة في واجهة إدارة الحاويات وفي README:
/// التبويبات والسجل والمفضلة معزولين لكل حاوية، بصح الكوكيز
/// (تسجيل الدخول) مشتركة بين كل الحاويات لأن WebView تاع أندرويد
/// عندها مخزن كوكيز واحد لكل التطبيق.
class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key, required this.state});

  final BrowserState state;

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  final Map<String, WebViewController> _controllers = <String, WebViewController>{};
  final Map<String, String> _loadedUrl = <String, String>{};
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _homeSearchController = TextEditingController();
  final FocusNode _addressFocusNode = FocusNode();
  String? _addressTabId;

  @override
  void dispose() {
    _addressController.dispose();
    _homeSearchController.dispose();
    _addressFocusNode.dispose();
    super.dispose();
  }

  BrowserState get _state => widget.state;

  // ---------- WebView ----------

  WebViewController _controllerFor(BrowserTab tab) {
    final existing = _controllers[tab.id];
    if (existing != null) {
      _loadIfNeeded(tab, existing);
      return existing;
    }
    final controller = WebViewController();
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            // مانع الإعلانات: منع التنقلات لمواقع إعلانات معروفة.
            // هادا يمنع غير التنقلات (روابط/تحويلات) — ما يقدرش يمنع
            // موارد فرعية داخل صفحة (شوف README).
            if (_state.shouldBlockNavigation(request.url)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageStarted: (url) {
            _loadedUrl[tab.id] = url;
            _state.updateTabUrl(tab.id, url);
          },
          onPageFinished: (url) async {
            _loadedUrl[tab.id] = url;
            _state.updateTabUrl(tab.id, url);
            final title = await controller.getTitle();
            final displayTitle = (title == null || title.isEmpty)
                ? displayTitleForUrl(url)
                : title;
            _state.updateTabTitle(tab.id, displayTitle);
            _state.addHistory(displayTitle, url, isPrivate: tab.isPrivate);
            if (_state.adBlockEnabled) {
              // فلتر تجميلي (أفضل جهد): إخفاء حاويات إعلانات شائعة.
              try {
                await controller.runJavaScript(
                  AdBlocker.cosmeticFilterScript,
                );
              } catch (_) {
                // بعض الصفحات ترفض الحقن — ما يأثرش على التصفح.
              }
            }
          },
          onUrlChange: (change) {
            final url = change.url;
            if (url != null) {
              _loadedUrl[tab.id] = url;
              _state.updateTabUrl(tab.id, url);
            }
          },
        ),
      );
    _controllers[tab.id] = controller;
    _loadIfNeeded(tab, controller);
    return controller;
  }

  void _loadIfNeeded(BrowserTab tab, WebViewController controller) {
    if (tab.isHome) return;
    if (_loadedUrl[tab.id] == tab.url) return;
    _loadedUrl[tab.id] = tab.url;
    unawaited(controller.loadRequest(Uri.parse(tab.url)));
  }

  void _dropController(String tabId) {
    _controllers.remove(tabId);
    _loadedUrl.remove(tabId);
  }

  // ---------- تنقل ----------

  void _goTo(String input) {
    if (kIsWeb) {
      // نسخة الويب ما عندهاش WebView أصلاً: webview_flutter بلا
      // تنفيذية ويب، وloadRequest يرمي UnimplementedError — فالرابط
      // يفتح في تبويب جديد في متصفح المستخدم، والتبويب يبقى في
      // الصفحة الرئيسية. في أندرويد يبقى السلوك القديم (WebView
      // داخل التطبيق).
      final url = resolveInput(input);
      unawaited(
        launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
          // لازم _blank صراحة: بلا اسم نافذة، بعض المتصفحات تفتح
          // الرابط في نفس التبويب بدل تبويب جديد.
          webOnlyWindowName: '_blank',
        ),
      );
      _addressFocusNode.unfocus();
      return;
    }
    _state.navigateActiveTab(input);
    _addressFocusNode.unfocus();
  }

  Future<void> _goBack() async {
    final tab = _state.activeTab;
    if (tab == null) return;
    final controller = _controllers[tab.id];
    if (controller == null) return;
    if (await controller.canGoBack()) await controller.goBack();
  }

  Future<void> _goForward() async {
    final tab = _state.activeTab;
    if (tab == null) return;
    final controller = _controllers[tab.id];
    if (controller == null) return;
    if (await controller.canGoForward()) await controller.goForward();
  }

  Future<void> _reload() async {
    final tab = _state.activeTab;
    if (tab == null) return;
    final controller = _controllers[tab.id];
    if (controller == null) return;
    await controller.reload();
  }

  void _goHome() {
    _state.goHomeForActiveTab();
  }

  // ---------- واجهة ----------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final tab = _state.activeTab;
        if (tab != null && _addressTabId != tab.id) {
          _addressController.text = tab.isHome ? '' : tab.url;
          _addressTabId = tab.id;
        }
        final isBookmarked =
            tab != null && !tab.isHome && _state.isBookmarked(tab.url);
        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: SimbaColors.gold,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'S',
                    style: TextStyle(
                      color: SimbaColors.background,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'SIMBA',
                  style: TextStyle(
                    color: SimbaColors.gold,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.bookmark_border),
                tooltip: 'المفضلة',
                onPressed: _showBookmarksSheet,
              ),
              IconButton(
                icon: const Icon(Icons.history),
                tooltip: 'السجل',
                onPressed: _showHistorySheet,
              ),
              PopupMenuButton<String>(
                tooltip: 'خيارات',
                onSelected: _onMenuSelected,
                itemBuilder: (context) => [
                  CheckedPopupMenuItem(
                    value: 'adblock',
                    checked: _state.adBlockEnabled,
                    child: Text(
                      'مانع الإعلانات'
                      '${_state.blockedAdsCount > 0 ? ' — حُجب: ${_state.blockedAdsCount}' : ''}',
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'private_tab',
                    child: Text('تبويب خاص جديد'),
                  ),
                  const PopupMenuItem(
                    value: 'containers',
                    child: Text('إدارة الحاويات'),
                  ),
                  const PopupMenuItem(
                    value: 'bookmarks',
                    child: Text('المفضلة'),
                  ),
                  const PopupMenuItem(
                    value: 'history',
                    child: Text('السجل'),
                  ),
                  const PopupMenuItem(
                    value: 'clear',
                    child: Text('مسح بيانات التصفح'),
                  ),
                  const PopupMenuItem(
                    value: 'about',
                    child: Text('عن التطبيق'),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              ContainerBar(
                containers: _state.containers,
                activeContainerId: _state.activeContainerId,
                onSelect: _state.setActiveContainer,
                onAdd: _showAddContainerDialog,
                onManage: _showContainersSheet,
              ),
              _buildTabBar(),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: AddressBar(
                  controller: _addressController,
                  focusNode: _addressFocusNode,
                  onSubmitted: _goTo,
                ),
              ),
              Expanded(
                child: tab == null
                    ? const Center(child: Text('ما كاين حتى تبويب'))
                    : tab.isHome
                        ? _buildHomeView()
                        : WebViewWidget(controller: _controllerFor(tab)),
              ),
              _buildBottomToolbar(isBookmarked),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabBar() {
    final tabs = _state.tabsOfContainer(_state.activeContainerId);
    final activeId = _state.activeTab?.id;
    return Container(
      color: SimbaColors.surface,
      height: 44,
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Row(
        children: [
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final tab in tabs)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6, top: 6, bottom: 6),
                    child: InkWell(
                      onTap: () => _state.setActiveTab(tab.id),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 150),
                        padding:
                            const EdgeInsetsDirectional.only(start: 10, end: 2),
                        decoration: BoxDecoration(
                          color: tab.id == activeId
                              ? SimbaColors.gold.withValues(alpha: 0.2)
                              : SimbaColors.surfaceLight,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: tab.id == activeId
                                ? SimbaColors.gold
                                : SimbaColors.line,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (tab.isPrivate)
                              const Padding(
                                padding: EdgeInsetsDirectional.only(end: 4),
                                child: Icon(
                                  Icons.visibility_off,
                                  size: 14,
                                  color: SimbaColors.gold,
                                ),
                              ),
                            Flexible(
                              child: Text(
                                tab.title,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: tab.id == activeId
                                      ? SimbaColors.gold
                                      : SimbaColors.ink,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => _closeTab(tab),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.close, size: 15),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'تبويب جديد',
            onPressed: () => _state.newTab(),
          ),
        ],
      ),
    );
  }

  /// غلق تبويب. إذا كان آخر تبويب خاص، الكوكيز تتمسح (أندرويد
  /// فقط — في الويب ما كاين WebView أصلاً، فما كاين والو يتمسح).
  /// ملاحظة صادقة: الكوكيز مشتركة لكل التطبيق، فالمسح يمسح حتى
  /// كوكيز التبويبات العادية — هادي حدود المنصة، مش عزل حقيقي.
  Future<void> _closeTab(BrowserTab tab) async {
    final wasPrivate = tab.isPrivate;
    _dropController(tab.id);
    _state.closeTab(tab.id);
    if (wasPrivate && !_state.hasPrivateTabs && !kIsWeb) {
      try {
        await WebViewCookieManager().clearCookies();
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تسكر آخر تبويب خاص — تم مسح الكوكيز'),
        ),
      );
    }
  }

  Widget _buildBottomToolbar(bool isBookmarked) {
    return Container(
      color: SimbaColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'رجوع',
            onPressed: _goBack,
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward),
            tooltip: 'تقدم',
            onPressed: _goForward,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'إعادة تحميل',
            onPressed: _reload,
          ),
          IconButton(
            icon: Icon(
              isBookmarked ? Icons.star : Icons.star_border,
              color: isBookmarked ? SimbaColors.gold : null,
            ),
            tooltip: 'حفظ في المفضلة',
            onPressed: () {
              final saved = _state.toggleBookmarkForActiveTab();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    saved ? 'تحفظ في المفضلة' : 'تحذف من المفضلة',
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: 'الرئيسية',
            onPressed: _goHome,
          ),
        ],
      ),
    );
  }

  Widget _buildHomeView() {
    final container = _state.activeContainer;
    final isPrivate = _state.activeTab?.isPrivate ?? false;
    const quickLinks = <(String, String)>[
      ('Google', 'https://www.google.com'),
      ('YouTube', 'https://www.youtube.com'),
      ('Wikipedia', 'https://www.wikipedia.org'),
      ('GitHub', 'https://github.com'),
      ('DuckDuckGo', 'https://duckduckgo.com'),
    ];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (isPrivate)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SimbaColors.gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: SimbaColors.gold.withValues(alpha: 0.4),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.visibility_off,
                  color: SimbaColors.gold,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'أنت في الوضع الخاص — هاد التبويب ما يتسجلش في '
                    'السجل، ويتحذف كي يتسكر، والكوكيز تتمسح كي يتسكر '
                    'آخر تبويب خاص. بصح الكوكيز مشتركة مع التبويبات '
                    'العادية في أندرويد — حدود المنصة.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        const Center(
          child: Text(
            'SIMBA',
            style: TextStyle(
              fontSize: 54,
              fontWeight: FontWeight.w900,
              color: SimbaColors.gold,
              letterSpacing: 8,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: ContainerPill(
            name: 'الحاوية: ${container.name}',
            color: container.color,
            selected: true,
          ),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _homeSearchController,
          textInputAction: TextInputAction.go,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            hintText: 'ابحث أو اكتب رابط…',
            prefixIcon: Icon(Icons.search),
            contentPadding:
                EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onSubmitted: (value) {
            _homeSearchController.clear();
            _goTo(value);
          },
        ),
        const SizedBox(height: 24),
        const Text(
          'روابط سريعة',
          style: TextStyle(
            color: SimbaColors.muted,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, url) in quickLinks)
              OutlinedButton(
                onPressed: () => _goTo(url),
                child: Text(label),
              ),
          ],
        ),
        const SizedBox(height: 32),
        const Text(
          'الحاويات تعزل التبويبات والسجل والمفضلة.\n'
          'تسجيل الدخول (الكوكيز) يتشارك بين الحاويات في أندرويد — حدود المنصة.',
          textAlign: TextAlign.center,
          style: TextStyle(color: SimbaColors.muted, fontSize: 12),
        ),
      ],
    );
  }

  // ---------- القوائم ----------

  void _onMenuSelected(String value) {
    switch (value) {
      case 'adblock':
        // في الويب الزر يبان بصح ما يأثرش (ما كاين WebView أصلاً).
        unawaited(_state.setAdBlockEnabled(!_state.adBlockEnabled));
      case 'private_tab':
        _state.newTab(isPrivate: true);
      case 'containers':
        _showContainersSheet();
      case 'bookmarks':
        _showBookmarksSheet();
      case 'history':
        _showHistorySheet();
      case 'clear':
        _confirmClearData();
      case 'about':
        _showAboutDialog();
    }
  }

  void _showBookmarksSheet() {
    final container = _state.activeContainer;
    final items = _state.bookmarksOfContainer(container.id);
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('المفضلة — ${container.name}'),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('ما كاين حتى موقع محفوظ في هاد الحاوية.'),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final bookmark = items[i];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: container.color,
                        radius: 6,
                      ),
                      title: Text(
                        bookmark.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        bookmark.url,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          _state.removeBookmark(bookmark.id);
                          Navigator.pop(context);
                        },
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _goTo(bookmark.url);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showHistorySheet() {
    final container = _state.activeContainer;
    final items = _state.historyOfContainer(container.id);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              ListTile(
                title: Text('السجل — ${container.name}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () {
                        _state.clearHistory(containerId: container.id);
                        Navigator.pop(context);
                      },
                      child: const Text('مسح'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('السجل فارغ في هاد الحاوية.'),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final entry = items[i];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: container.color,
                          radius: 6,
                        ),
                        title: Text(
                          entry.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          entry.url,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          _goTo(entry.url);
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showContainersSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => ListenableBuilder(
        listenable: _state,
        builder: (context, _) {
          final containers = _state.containers;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'إدارة الحاويات',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _showAddContainerDialog();
                        },
                        icon: const Icon(Icons.add),
                        label: Text(
                          'جديدة (${containers.length}/${BrowserState.maxContainers})',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final container in containers)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: container.color,
                        radius: 10,
                      ),
                      title: Text(container.name),
                      subtitle: Text(
                        '${_state.tabsOfContainer(container.id).length} تبويبات'
                        '${container.id == _state.activeContainerId ? ' • نشطة' : ''}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            tooltip: 'تغيير الاسم',
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _showRenameDialog(container);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'حذف',
                            onPressed: containers.length <= 1
                                ? null
                                : () {
                                    Navigator.pop(sheetContext);
                                    _confirmDeleteContainer(container);
                                  },
                          ),
                        ],
                      ),
                      onTap: () {
                        _state.setActiveContainer(container.id);
                        Navigator.pop(sheetContext);
                      },
                    ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SimbaColors.gold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: SimbaColors.gold.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Text(
                      'ملاحظة صادقة: الحاويات تعزل التبويبات والسجل '
                      'والمفضلة. تسجيل الدخول (الكوكيز) يتشارك بين كل '
                      'الحاويات في أندرويد، لأن WebView عندها مخزن كوكيز '
                      'واحد لكل التطبيق — هادي حدود المنصة، مش مشكل في التطبيق.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAddContainerDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => _AddContainerDialog(
        onAdd: (name, color) {
          final added = _state.addContainer(name, color: color);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                added == null
                    ? 'وصلتي للحد: 8 حاويات كحد أقصى'
                    : 'تضافت الحاوية "${added.name}"',
              ),
            ),
          );
        },
      ),
    );
  }

  void _showRenameDialog(BrowserContainer container) {
    final controller = TextEditingController(text: container.name);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تغيير اسم الحاوية'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'اسم الحاوية'),
          onSubmitted: (_) {
            _state.renameContainer(container.id, controller.text);
            Navigator.pop(context);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              _state.renameContainer(container.id, controller.text);
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteContainer(BrowserContainer container) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('حذف "${container.name}"؟'),
        content: const Text(
          'تبويبات وسجل ومفضلة هاد الحاوية يتحذفو. '
          'الكوكيز ما تتحذفش لأنها مشتركة بين كل الحاويات.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              for (final tab in _state.tabsOfContainer(container.id)) {
                _dropController(tab.id);
              }
              _state.removeContainer(container.id);
              Navigator.pop(context);
            },
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  void _confirmClearData() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('مسح بيانات التصفح؟'),
        content: const Text(
          'هادا يمسح الكوكيز والكاش لكل التطبيق — عام، '
          'مش للحاوية وحدها، لأن الكوكيز مشتركة بين كل الحاويات.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await WebViewCookieManager().clearCookies();
              for (final controller in _controllers.values) {
                await controller.clearCache();
              }
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تم مسح الكوكيز والكاش لكل التطبيق'),
                ),
              );
            },
            child: const Text('مسح'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('عن SIMBA'),
        content: const Text(
          'SIMBA — متصفح بحاويات على طريقة فايرفوكس.\n\n'
          '• تبويبات، شريط عنوان، مفضلة وسجل.\n'
          '• حاويات (حتى 8) تعزل التبويبات والسجل والمفضلة.\n'
          '• مانع إعلانات: يمنع التنقلات لمواقع إعلانات معروفة '
          'ويخفي حاويات إعلانات شائعة — بصح ما يقدرش يمنع سكربتات '
          'وصور الإعلانات داخل صفحة (حدود webview_flutter).\n'
          '• الوضع الخاص: تبويب خاص ما يتسجلش في السجل، وما يترجعش '
          'بعد إعادة التشغيل، والكوكيز تتمسح كي يتسكر آخر تبويب '
          'خاص — بصح الكوكيز مشتركة مع التبويبات العادية في '
          'أندرويد، فالمسح يمسح الكل.\n'
          '• تسجيل الدخول (الكوكيز) يتشارك بين الحاويات في أندرويد — '
          'حدود منصة WebView.\n'
          '• بلا تبديل هوية، بلا إخفاء بصمة، بلا تظاهر بجهاز آخر.\n\n'
          'الإصدار 1.0.6',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('تمام'),
          ),
        ],
      ),
    );
  }
}

/// نافذة إضافة حاوية: اسم + اختيار لون.
class _AddContainerDialog extends StatefulWidget {
  const _AddContainerDialog({required this.onAdd});

  final void Function(String name, Color color) onAdd;

  @override
  State<_AddContainerDialog> createState() => _AddContainerDialogState();
}

class _AddContainerDialogState extends State<_AddContainerDialog> {
  final _nameController = TextEditingController();
  int _selectedColor = 0;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('حاوية جديدة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'اسم الحاوية'),
          ),
          const SizedBox(height: 16),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text('اللون'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < containerPalette.length; i++)
                InkWell(
                  onTap: () => setState(() => _selectedColor = i),
                  child: CircleAvatar(
                    backgroundColor: containerPalette[i],
                    radius: 16,
                    child: _selectedColor == i
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () {
            widget.onAdd(
              _nameController.text,
              containerPalette[_selectedColor],
            );
            Navigator.pop(context);
          },
          child: const Text('إضافة'),
        ),
      ],
    );
  }
}
