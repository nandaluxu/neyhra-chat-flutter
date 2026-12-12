import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/neyhra_api.dart';

class AppState extends ChangeNotifier {
  final NeyhraApi api = NeyhraApi();

  String clientId = '';
  String userName = 'Kamu';
  String authToken = '';
  int coins = 0;
  int gems = 0;
  int onlineCount = 1;
  bool isLoggedIn = false;

  ThemeMode themeMode = ThemeMode.dark;
  bool rpDefault = false;
  bool voiceNoteEnabled = false;
  String voiceLang = 'ja';
  String voiceCode = '';

  // Secret unlocks
  bool devUnlocked = false;
  bool mediaUnlocked = false;
  bool callUnlocked = false;
  bool chessUnlocked = false;
  bool groupUnlocked = false;
  bool voiceUnlocked = false;

  // Lorka dev mode
  bool useLorka = false;
  String lorkaModel = '';
  List<String> lorkaModels = [];

  AppConfig config = const AppConfig();
  List<CharacterItem> chars = [];
  Map<String, CharStat> charStats = {};
  bool loadingChars = true;
  String? charsError;

  // Local recent chats & history
  List<String> recentCharIds = [];
  final Map<String, List<ChatMessage>> _histories = {};

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    clientId = prefs.getString('nh_cid') ?? _genId();
    await prefs.setString('nh_cid', clientId);

    userName = prefs.getString('nh_name') ?? 'Kamu';
    authToken = prefs.getString('nh_token') ?? '';
    isLoggedIn = authToken.isNotEmpty;

    final tm = prefs.getString('nh_theme') ?? 'dark';
    themeMode = tm == 'light' ? ThemeMode.light : ThemeMode.dark;

    rpDefault = prefs.getBool('nh_rp') ?? false;
    voiceNoteEnabled = prefs.getBool('nh_vn') ?? false;
    voiceLang = prefs.getString('nh_vlang') ?? 'ja';
    voiceCode = prefs.getString('nh_vcode') ?? '';

    devUnlocked = prefs.getBool('nh_dev') ?? false;
    mediaUnlocked = prefs.getBool('nh_media') ?? false;
    callUnlocked = prefs.getBool('nh_call') ?? false;
    chessUnlocked = prefs.getBool('nh_chess') ?? false;
    groupUnlocked = prefs.getBool('nh_group') ?? false;
    voiceUnlocked = prefs.getBool('nh_vunlock') ?? false;

    useLorka = prefs.getBool('nh_lorka') ?? false;
    lorkaModel = prefs.getString('nh_lorka_model') ?? '';
    recentCharIds = prefs.getStringList('nh_recent') ?? [];

    notifyListeners();

    await Future.wait([
      loadChars(),
      _loadMeta(),
    ]);
  }

  String _genId() {
    final r = Random();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(14, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<void> _loadMeta() async {
    try {
      config = await api.fetchConfig();
      if (config.voiceOn) voiceUnlocked = true;
      onlineCount = await api.pingOnline(clientId);
      if (authToken.isNotEmpty) {
        final me = await api.fetchMe(authToken);
        if (me != null) {
          userName = (me['name'] ?? me['username'] ?? userName).toString();
          coins = int.tryParse((me['coins'] ?? 0).toString()) ?? 0;
          gems = int.tryParse((me['gems'] ?? 0).toString()) ?? 0;
          isLoggedIn = true;
        }
      }
      if (devUnlocked) {
        lorkaModels = await api.fetchLorkaModels();
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> loadChars() async {
    loadingChars = true;
    charsError = null;
    notifyListeners();
    try {
      final list = await api.fetchChars();
      chars = list;
      charStats = await api.fetchCharStats(token: authToken);
    } catch (e) {
      charsError = e.toString();
    } finally {
      loadingChars = false;
      notifyListeners();
    }
  }

  CharacterItem? findChar(String id) {
    for (final c in chars) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<List<ChatMessage>> getHistory(String charId) async {
    if (_histories.containsKey(charId)) return _histories[charId]!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('nh_hist_$charId');
    if (raw != null && raw.isNotEmpty) {
      try {
        final arr = jsonDecode(raw) as List;
        final list = arr.whereType<Map<String, dynamic>>().map(ChatMessage.fromJson).toList();
        _histories[charId] = list;
        return list;
      } catch (_) {}
    }
    _histories[charId] = [];
    return _histories[charId]!;
  }

  Future<void> saveHistory(String charId, List<ChatMessage> msgs) async {
    _histories[charId] = List<ChatMessage>.from(msgs);
    final prefs = await SharedPreferences.getInstance();
    final trimmed = msgs.length > 60 ? msgs.sublist(msgs.length - 60) : msgs;
    await prefs.setString('nh_hist_$charId', jsonEncode(trimmed.map((e) => e.toJson()).toList()));
    recentCharIds.remove(charId);
    recentCharIds.insert(0, charId);
    if (recentCharIds.length > 12) recentCharIds = recentCharIds.sublist(0, 12);
    await prefs.setStringList('nh_recent', recentCharIds);
    notifyListeners();
  }

  Future<void> clearHistory(String charId) async {
    _histories[charId] = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('nh_hist_$charId');
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode m) async {
    themeMode = m;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nh_theme', m == ThemeMode.light ? 'light' : 'dark');
    notifyListeners();
  }

  Future<void> setUserName(String name) async {
    if (name.trim().isEmpty) return;
    userName = name.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nh_name', userName);
    notifyListeners();
  }

  Future<void> setRpDefault(bool v) async {
    rpDefault = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('nh_rp', v);
    notifyListeners();
  }

  Future<void> setVoiceNoteEnabled(bool v) async {
    voiceNoteEnabled = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('nh_vn', v);
    notifyListeners();
  }

  Future<void> setVoiceLang(String lang) async {
    voiceLang = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nh_vlang', lang);
    notifyListeners();
  }

  Future<void> setLorka(bool enabled, {String? model}) async {
    useLorka = enabled;
    if (model != null) lorkaModel = model;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('nh_lorka', useLorka);
    await prefs.setString('nh_lorka_model', lorkaModel);
    notifyListeners();
  }

  Future<String> submitSecretCode(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty) return 'Masukkan kode terlebih dahulu.';
    final h = NeyhraApi.hash53(code);
    final prefs = await SharedPreferences.getInstance();
    final unlocked = <String>[];

    if (config.devHash.isNotEmpty && h == config.devHash) {
      devUnlocked = true;
      await prefs.setBool('nh_dev', true);
      lorkaModels = await api.fetchLorkaModels();
      unlocked.add('Mode Dev (Lorka)');
    }
    if (config.mediaHash.isNotEmpty && h == config.mediaHash) {
      mediaUnlocked = true;
      await prefs.setBool('nh_media', true);
      unlocked.add('Media');
    }
    if (config.callHash.isNotEmpty && h == config.callHash) {
      callUnlocked = true;
      await prefs.setBool('nh_call', true);
      unlocked.add('Call');
    }
    if (config.chessHash.isNotEmpty && h == config.chessHash) {
      chessUnlocked = true;
      await prefs.setBool('nh_chess', true);
      unlocked.add('Catur');
    }
    if (config.groupHash.isNotEmpty && h == config.groupHash) {
      groupUnlocked = true;
      await prefs.setBool('nh_group', true);
      unlocked.add('Grup');
    }

    if (unlocked.isEmpty) {
      final ok = await api.unlockVoiceCode(code);
      if (ok) {
        voiceUnlocked = true;
        voiceCode = code;
        voiceNoteEnabled = true;
        await prefs.setBool('nh_vunlock', true);
        await prefs.setString('nh_vcode', code);
        await prefs.setBool('nh_vn', true);
        unlocked.add('Voice Note Anime');
      }
    }

    notifyListeners();
    if (unlocked.isNotEmpty) {
      return 'Berhasil membuka: ${unlocked.join(', ')}';
    }
    return 'Kode tidak valid atau belum terdaftar.';
  }

  Future<String?> login(String username, String password) async {
    final res = await api.login(username, password);
    if (res['token'] != null) {
      authToken = res['token'].toString();
      isLoggedIn = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nh_token', authToken);
      await _loadMeta();
      return null;
    }
    return (res['error'] ?? 'Login gagal').toString();
  }

  Future<String?> register(String username, String password, String display) async {
    final res = await api.register(username, password, display);
    if (res['token'] != null) {
      authToken = res['token'].toString();
      isLoggedIn = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nh_token', authToken);
      await _loadMeta();
      return null;
    }
    return (res['error'] ?? 'Registrasi gagal').toString();
  }

  Future<void> logout() async {
    authToken = '';
    isLoggedIn = false;
    coins = 0;
    gems = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('nh_token');
    notifyListeners();
  }
}
