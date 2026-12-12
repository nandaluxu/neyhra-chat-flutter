class CharacterVoice {
  final String key;
  final String label;
  const CharacterVoice({required this.key, required this.label});

  factory CharacterVoice.fromJson(Map<String, dynamic> j) => CharacterVoice(
        key: (j['key'] ?? '').toString(),
        label: (j['label'] ?? j['key'] ?? '').toString(),
      );
}

class CharacterItem {
  final String id;
  final String name;
  final String tagline;
  final String gender;
  final String avatar;
  final String greeting;
  final bool custom;
  final bool vision;
  final bool relOff;
  final bool lifeOff;
  final bool novoice;
  final List<CharacterVoice> voices;
  final String creator;

  const CharacterItem({
    required this.id,
    required this.name,
    required this.tagline,
    required this.gender,
    required this.avatar,
    required this.greeting,
    this.custom = false,
    this.vision = false,
    this.relOff = false,
    this.lifeOff = false,
    this.novoice = false,
    this.voices = const [],
    this.creator = 'Neyhra',
  });

  factory CharacterItem.fromJson(Map<String, dynamic> j) {
    final rawVoices = j['voices'];
    final vList = <CharacterVoice>[];
    if (rawVoices is List) {
      for (final item in rawVoices) {
        if (item is Map<String, dynamic>) {
          vList.add(CharacterVoice.fromJson(item));
        }
      }
    }
    return CharacterItem(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? 'Karakter').toString(),
      tagline: (j['tagline'] ?? '').toString(),
      gender: (j['gender'] ?? '').toString(),
      avatar: (j['avatar'] ?? '').toString(),
      greeting: (j['greeting'] ?? '').toString(),
      custom: j['custom'] == true,
      vision: j['vision'] == true,
      relOff: j['relOff'] == true,
      lifeOff: j['lifeOff'] == true,
      novoice: j['novoice'] == true,
      voices: vList,
      creator: (j['creator'] ?? 'Neyhra').toString(),
    );
  }
}

class ChatMessage {
  final String id;
  final String role; // 'user' | 'assistant'
  final String text;
  final String? jpText;
  final bool hasVoiceNote;
  final DateTime timestamp;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    this.jpText,
    this.hasVoiceNote = false,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'text': text,
        'jpText': jpText,
        'hasVoiceNote': hasVoiceNote,
        'ts': timestamp.millisecondsSinceEpoch,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: (j['id'] ?? '').toString(),
        role: (j['role'] ?? 'assistant').toString(),
        text: (j['text'] ?? '').toString(),
        jpText: j['jpText']?.toString(),
        hasVoiceNote: j['hasVoiceNote'] == true,
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          (j['ts'] is int) ? j['ts'] as int : DateTime.now().millisecondsSinceEpoch,
        ),
      );
}

class CharStat {
  final int likes;
  final int comments;
  const CharStat({this.likes = 0, this.comments = 0});
}

class CharComment {
  final String id;
  final String author;
  final String avatar;
  final String text;
  final String timeLabel;
  final bool mine;

  const CharComment({
    required this.id,
    required this.author,
    required this.avatar,
    required this.text,
    required this.timeLabel,
    this.mine = false,
  });

  factory CharComment.fromJson(Map<String, dynamic> j) => CharComment(
        id: (j['id'] ?? j['_id'] ?? '').toString(),
        author: (j['name'] ?? j['username'] ?? j['author'] ?? 'Anonim').toString(),
        avatar: (j['avatar'] ?? '').toString(),
        text: (j['text'] ?? j['body'] ?? '').toString(),
        timeLabel: (j['ago'] ?? j['at'] ?? '').toString(),
        mine: j['mine'] == true,
      );
}

class GlobalChatMsg {
  final String id;
  final String author;
  final String avatar;
  final String text;
  final String time;
  final bool mine;

  const GlobalChatMsg({
    required this.id,
    required this.author,
    required this.avatar,
    required this.text,
    required this.time,
    this.mine = false,
  });

  factory GlobalChatMsg.fromJson(Map<String, dynamic> j, String myName) {
    final name = (j['name'] ?? j['user'] ?? j['author'] ?? 'Anonim').toString();
    return GlobalChatMsg(
      id: (j['id'] ?? '').toString(),
      author: name,
      avatar: (j['avatar'] ?? '').toString(),
      text: (j['text'] ?? j['msg'] ?? '').toString(),
      time: (j['time'] ?? '').toString(),
      mine: j['mine'] == true || (myName.isNotEmpty && name.toLowerCase() == myName.toLowerCase()),
    );
  }
}

class AppConfig {
  final String devHash;
  final String mediaHash;
  final String callHash;
  final String chessHash;
  final String groupHash;
  final bool voiceOn;

  const AppConfig({
    this.devHash = '',
    this.mediaHash = '',
    this.callHash = '',
    this.chessHash = '',
    this.groupHash = '',
    this.voiceOn = false,
  });

  factory AppConfig.fromJson(Map<String, dynamic> j) => AppConfig(
        devHash: (j['devHash'] ?? '').toString(),
        mediaHash: (j['mediaHash'] ?? '').toString(),
        callHash: (j['callHash'] ?? '').toString(),
        chessHash: (j['chessHash'] ?? '').toString(),
        groupHash: (j['groupHash'] ?? '').toString(),
        voiceOn: j['voiceOn'] == true,
      );
}
