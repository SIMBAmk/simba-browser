import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/bookmark.dart';
import '../models/browser_container.dart';
import '../models/history_entry.dart';

/// واجهة تخزين الحاويات والمفضلة والسجل.
///
/// الإنتاج يستعمل SharedPreferences، والاختبارات تستعمل نسخة في الذاكرة.
abstract class BrowserStorage {
  Future<List<BrowserContainer>?> loadContainers();
  Future<void> saveContainers(List<BrowserContainer> containers);
  Future<List<Bookmark>?> loadBookmarks();
  Future<void> saveBookmarks(List<Bookmark> bookmarks);
  Future<List<HistoryEntry>?> loadHistory();
  Future<void> saveHistory(List<HistoryEntry> history);
  Future<bool?> loadAdBlockEnabled();
  Future<void> saveAdBlockEnabled(bool value);
}

/// التخزين الحقيقي على الجهاز باستعمال SharedPreferences.
class SharedPrefsBrowserStorage implements BrowserStorage {
  static const _containersKey = 'simba_containers';
  static const _bookmarksKey = 'simba_bookmarks';
  static const _historyKey = 'simba_history';
  static const _adBlockKey = 'simba_adblock_enabled';

  @override
  Future<List<BrowserContainer>?> loadContainers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_containersKey);
    if (raw == null) return null;
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => BrowserContainer.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveContainers(List<BrowserContainer> containers) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(containers.map((c) => c.toJson()).toList());
    await prefs.setString(_containersKey, raw);
  }

  @override
  Future<List<Bookmark>?> loadBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_bookmarksKey);
    if (raw == null) return null;
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Bookmark.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveBookmarks(List<Bookmark> bookmarks) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(bookmarks.map((b) => b.toJson()).toList());
    await prefs.setString(_bookmarksKey, raw);
  }

  @override
  Future<List<HistoryEntry>?> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null) return null;
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveHistory(List<HistoryEntry> history) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(history.map((h) => h.toJson()).toList());
    await prefs.setString(_historyKey, raw);
  }

  @override
  Future<bool?> loadAdBlockEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_adBlockKey);
  }

  @override
  Future<void> saveAdBlockEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_adBlockKey, value);
  }
}
