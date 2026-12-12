import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class NeyhraApi {
  static const String baseUrl = 'https://chat.neyhraplayground.my.id';

  static String resolveUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    if (path.startsWith('/')) return '$baseUrl$path';
    return '$baseUrl/$path';
  }

  /// Exact Dart port of cyrb53 / hash53 from neyhra-chat-vercel/public/index.html
  static String hash53(String input) {
    final norm = input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');
    int h1 = 0xdeadbeef;
    int h2 = 0x41c6ce57;
    for (int i = 0; i < norm.length; i++) {
      final ch = norm.codeUnitAt(i);
      h1 = _imul(h1 ^ ch, 2654435761);
      h2 = _imul(h2 ^ ch, 1597334677);
    }
    h1 = _imul(h1 ^ ((h1 & 0xFFFFFFFF) >> 16), 2246822507) ^
        _imul(h2 ^ ((h2 & 0xFFFFFFFF) >> 13), 3266489909);
    h2 = _imul(h2 ^ ((h2 & 0xFFFFFFFF) >> 16), 2246822507) ^
        _imul(h1 ^ ((h1 & 0xFFFFFFFF) >> 13), 3266489909);
    final hi = (h2 & 0x1FFFFF);
    final lo = (h1 & 0xFFFFFFFF);
    final combined = hi * 4294967296 + lo;
    return combined.toRadixString(16);
  }

  static int _imul(int a, int b) {
    final a32 = a & 0xFFFFFFFF;
    final b32 = b & 0xFFFFFFFF;
    final ah = (a32 >> 16) & 0xFFFF;
    final al = a32 & 0xFFFF;
    final bh = (b32 >> 16) & 0xFFFF;
    final bl = b32 & 0xFFFF;
    return ((al * bl) + (((ah * bl + al * bh) << 16) & 0xFFFFFFFF)) & 0xFFFFFFFF;
  }

  Map<String, String> _headers({String? token, Map<String, String>? extra}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
    }
    if (extra != null) h.addAll(extra);
    return h;
  }

  Future<List<CharacterItem>> fetchChars() async {
    final res = await http
        .get(Uri.parse('$baseUrl/api/chars'), headers: _headers())
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Gagal memuat karakter (${res.statusCode})');
    final decoded = jsonDecode(res.body);
    final list = decoded is List ? decoded : (decoded is Map && decoded['chars'] is List ? decoded['chars'] as List : []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(CharacterItem.fromJson)
        .toList();
  }

  Future<AppConfig> fetchConfig() async {
    final res = await http
        .get(Uri.parse('$baseUrl/api/config'), headers: _headers())
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return const AppConfig();
    final j = jsonDecode(res.body);
    if (j is Map<String, dynamic>) return AppConfig.fromJson(j);
    return const AppConfig();
  }

  Future<int> pingOnline(String clientId) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/online'),
            headers: _headers(),
            body: jsonEncode({'clientId': clientId}),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j is Map && j['count'] is int) return j['count'] as int;
      }
    } catch (_) {}
    return 1;
  }

  Future<bool> unlockVoiceCode(String code) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/unlock'),
            headers: _headers(),
            body: jsonEncode({'code': code}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        return j is Map && j['ok'] == true;
      }
    } catch (_) {}
    return false;
  }

  Future<List<String>> fetchLorkaModels() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/lorka/models'), headers: _headers())
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j is Map && j['models'] is List) {
          return (j['models'] as List).map((e) => e.toString()).toList();
        }
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, dynamic>> sendChat({
    required String clientId,
    required String charId,
    required String message,
    required String userName,
    required List<Map<String, String>> history,
    bool rp = false,
    bool voiceOn = false,
    String voiceLang = 'ja',
    String? lorkaModel,
    String? token,
  }) async {
    final payload = <String, dynamic>{
      'clientId': clientId,
      'char': charId,
      'message': message,
      'userName': userName,
      'history': history,
      'rp': rp,
      'qr': true,
    };
    if (voiceOn) {
      payload['voice'] = {'on': true, 'lang': voiceLang};
    }
    if (lorkaModel != null && lorkaModel.isNotEmpty) {
      payload['engine'] = {'name': 'lorka', 'model': lorkaModel};
    }
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/chat'),
          headers: _headers(token: token),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 45));
    if (res.statusCode != 200) {
      throw Exception('Error server (${res.statusCode})');
    }
    final j = jsonDecode(res.body);
    return j is Map<String, dynamic> ? j : {};
  }

  Future<Uint8List?> fetchTtsAudio({
    required String charId,
    required String text,
    String? voiceCode,
    String? voiceKey,
  }) async {
    final extra = <String, String>{};
    if (voiceCode != null && voiceCode.isNotEmpty) {
      extra['x-voice-code'] = voiceCode;
    }
    final body = <String, dynamic>{'char': charId, 'text': text};
    if (voiceKey != null && voiceKey.isNotEmpty) {
      body['voice'] = voiceKey;
    }
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/tts'),
          headers: _headers(extra: extra),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
      return res.bodyBytes;
    }
    return null;
  }

  Future<Map<String, CharStat>> fetchCharStats({String? token}) async {
    final out = <String, CharStat>{};
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/charstats'),
            headers: _headers(token: token),
            body: jsonEncode({}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        final map = j is Map && j['stats'] is Map ? j['stats'] as Map : (j is Map ? j : {});
        map.forEach((k, v) {
          if (v is Map) {
            out[k.toString()] = CharStat(
              likes: int.tryParse((v['likes'] ?? 0).toString()) ?? 0,
              comments: int.tryParse((v['comments'] ?? 0).toString()) ?? 0,
            );
          }
        });
      }
    } catch (_) {}
    return out;
  }

  Future<Map<String, dynamic>> fetchCharSocial(String charId, {String? token}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/charsocial'),
            headers: _headers(token: token),
            body: jsonEncode({'char': charId}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j is Map<String, dynamic>) return j;
      }
    } catch (_) {}
    return {};
  }

  Future<Map<String, dynamic>> toggleCharLike(String charId, {String? token}) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/auth/charlike'),
          headers: _headers(token: token),
          body: jsonEncode({'char': charId}),
        )
        .timeout(const Duration(seconds: 10));
    final j = jsonDecode(res.body);
    return j is Map<String, dynamic> ? j : {};
  }

  Future<String> fetchCharStory(String charId, {String? token}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/charstory'),
            headers: _headers(token: token),
            body: jsonEncode({'char': charId}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j is Map) return (j['story'] ?? j['text'] ?? '').toString();
      }
    } catch (_) {}
    return '';
  }

  Future<List<CharComment>> fetchCharComments(String charId, {String? token}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/charcomments'),
            headers: _headers(token: token),
            body: jsonEncode({'char': charId}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        final list = j is Map && j['comments'] is List ? j['comments'] as List : [];
        return list.whereType<Map<String, dynamic>>().map(CharComment.fromJson).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> postCharComment(String charId, String text, {String? token}) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/auth/charcomment'),
          headers: _headers(token: token),
          body: jsonEncode({'char': charId, 'text': text}),
        )
        .timeout(const Duration(seconds: 10));
    return res.statusCode == 200;
  }

  Future<List<String>> fetchCharGallery(String charId, {String? token}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/chargallery'),
            headers: _headers(token: token),
            body: jsonEncode({'char': charId}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        final list = j is Map && j['items'] is List
            ? j['items'] as List
            : (j is Map && j['gallery'] is List ? j['gallery'] as List : []);
        return list
            .map((e) => e is Map ? (e['url'] ?? e['src'] ?? '').toString() : e.toString())
            .where((u) => u.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  // Global Chat
  Future<List<GlobalChatMsg>> fetchGlobalChat(String myName, {String? token}) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/gc/history'),
            headers: _headers(token: token),
            body: jsonEncode({}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        final list = j is Map && j['messages'] is List ? j['messages'] as List : (j is List ? j : []);
        return list
            .whereType<Map<String, dynamic>>()
            .map((m) => GlobalChatMsg.fromJson(m, myName))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> sendGlobalChat(String text, {String? token, String? guestName}) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/gc/send'),
          headers: _headers(token: token),
          body: jsonEncode({'text': text, if (guestName != null) 'name': guestName}),
        )
        .timeout(const Duration(seconds: 10));
    return res.statusCode == 200;
  }

  // Auth
  Future<Map<String, dynamic>> login(String username, String password) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/auth/login'),
          headers: _headers(),
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 12));
    final j = jsonDecode(res.body);
    return j is Map<String, dynamic> ? j : {'error': 'Gagal login'};
  }

  Future<Map<String, dynamic>> register(String username, String password, String displayName) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/api/auth/register'),
          headers: _headers(),
          body: jsonEncode({'username': username, 'password': password, 'name': displayName}),
        )
        .timeout(const Duration(seconds: 12));
    final j = jsonDecode(res.body);
    return j is Map<String, dynamic> ? j : {'error': 'Gagal daftar'};
  }

  Future<Map<String, dynamic>?> fetchMe(String token) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/me'),
            headers: _headers(token: token),
            body: jsonEncode({}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j is Map<String, dynamic>) return j;
      }
    } catch (_) {}
    return null;
  }

  // Bonus, Quests & Leaderboard
  Future<Map<String, dynamic>> fetchBonus({String? token}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/api/auth/bonus'), headers: _headers(token: token), body: jsonEncode({}))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        if (j is Map<String, dynamic>) return j;
      }
    } catch (_) {}
    return {};
  }

  Future<Map<String, dynamic>> claimBonus({String? token}) async {
    final res = await http
        .post(Uri.parse('$baseUrl/api/auth/claim'), headers: _headers(token: token), body: jsonEncode({}))
        .timeout(const Duration(seconds: 10));
    final j = jsonDecode(res.body);
    return j is Map<String, dynamic> ? j : {};
  }

  Future<List<Map<String, dynamic>>> fetchQuests({String? token}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/api/auth/quests'), headers: _headers(token: token), body: jsonEncode({}))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        final list = j is Map && j['quests'] is List ? j['quests'] as List : [];
        return list.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> fetchLeaderboard({String? token}) async {
    try {
      final res = await http
          .post(Uri.parse('$baseUrl/api/auth/lb'), headers: _headers(token: token), body: jsonEncode({}))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j = jsonDecode(res.body);
        final list = j is Map && j['list'] is List
            ? j['list'] as List
            : (j is Map && j['users'] is List ? j['users'] as List : []);
        return list.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return [];
  }
}
