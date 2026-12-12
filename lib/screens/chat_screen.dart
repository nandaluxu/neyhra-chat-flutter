import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/neyhra_api.dart';
import '../state/app_state.dart';
import '../theme/neyhra_theme.dart';
import 'character_detail_screen.dart';

class ChatScreen extends StatefulWidget {
  final AppState state;
  final CharacterItem char;
  const ChatScreen({super.key, required this.state, required this.char});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final AudioPlayer _player = AudioPlayer();

  List<ChatMessage> _msgs = [];
  List<String> _quickReplies = [];
  bool _sending = false;
  bool _rpMode = false;
  bool _voiceOn = false;
  String _statusText = 'online';

  String? _playingMsgId;
  bool _loadingAudio = false;
  final Map<String, Uint8List> _audioCache = {};

  @override
  void initState() {
    super.initState();
    _rpMode = widget.state.rpDefault;
    _voiceOn = widget.state.voiceNoteEnabled && !widget.char.novoice;
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingMsgId = null);
    });
    _initHistory();
  }

  Future<void> _initHistory() async {
    final h = await widget.state.getHistory(widget.char.id);
    if (!mounted) return;
    if (h.isEmpty && widget.char.greeting.isNotEmpty) {
      _msgs = [
        ChatMessage(
          id: 'greet',
          role: 'assistant',
          text: widget.char.greeting,
          timestamp: DateTime.now(),
        ),
      ];
    } else {
      _msgs = List<ChatMessage>.from(h);
    }
    setState(() {});
    _scrollToBottom(jump: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    _player.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      if (jump) {
        _scroll.jumpTo(max);
      } else {
        _scroll.animateTo(
          max,
          duration: const Duration(milliseconds: 260),
          curve: NeyhraMotion.ease,
        );
      }
    });
  }

  Future<void> _playVoiceNote(ChatMessage msg) async {
    if (_playingMsgId == msg.id) {
      await _player.stop();
      setState(() => _playingMsgId = null);
      return;
    }
    setState(() {
      _loadingAudio = true;
      _playingMsgId = msg.id;
    });
    try {
      Uint8List? bytes = _audioCache[msg.id];
      if (bytes == null) {
        final ttsText = (msg.jpText != null && msg.jpText!.isNotEmpty) ? msg.jpText! : msg.text;
        bytes = await widget.state.api.fetchTtsAudio(
          charId: widget.char.id,
          text: ttsText,
          voiceCode: widget.state.voiceCode,
        );
        if (bytes != null) _audioCache[msg.id] = bytes;
      }
      if (bytes != null && mounted) {
        await _player.stop();
        await _player.play(BytesSource(bytes));
      } else if (mounted) {
        setState(() => _playingMsgId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Voice note butuh Voice Code aktif di Pengaturan.')),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _playingMsgId = null);
    } finally {
      if (mounted) setState(() => _loadingAudio = false);
    }
  }

  Future<void> _send([String? overrideText]) async {
    final text = (overrideText ?? _ctrl.text).trim();
    if (text.isEmpty || _sending) return;
    _ctrl.clear();

    // Check Reze secret code easter egg
    if (widget.char.id.toLowerCase().contains('reze') && !text.contains(' ') && text.length >= 4) {
      final resMsg = await widget.state.submitSecretCode(text);
      if (resMsg.startsWith('Berhasil') && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(resMsg)));
      }
    }

    final userMsg = ChatMessage(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      role: 'user',
      text: text,
      timestamp: DateTime.now(),
    );

    setState(() {
      _msgs.add(userMsg);
      _quickReplies = [];
      _sending = true;
      _statusText = 'mengetik...';
    });
    _scrollToBottom();

    try {
      final hist = _msgs
          .take(_msgs.length - 1)
          .toList()
          .reversed
          .take(18)
          .toList()
          .reversed
          .map((m) => {'role': m.role, 'content': m.text})
          .toList();

      final res = await widget.state.api.sendChat(
        clientId: widget.state.clientId,
        charId: widget.char.id,
        message: text,
        userName: widget.state.userName,
        history: hist,
        rp: _rpMode,
        voiceOn: _voiceOn,
        voiceLang: widget.state.voiceLang,
        lorkaModel: widget.state.useLorka ? widget.state.lorkaModel : null,
        token: widget.state.authToken,
      );

      final replyText = (res['reply'] ?? res['text'] ?? res['message'] ?? '...').toString();
      final jpText = res['jpText']?.toString();
      final hasVn = _voiceOn || res['vn'] == true || (jpText != null && jpText.isNotEmpty);
      final mood = res['mood']?.toString();
      final qr = res['qr'] is List ? (res['qr'] as List).map((e) => e.toString()).toList() : <String>[];

      final botMsg = ChatMessage(
        id: (res['id'] ?? 'b_${DateTime.now().millisecondsSinceEpoch}').toString(),
        role: 'assistant',
        text: replyText,
        jpText: jpText,
        hasVoiceNote: hasVn && !widget.char.novoice,
        timestamp: DateTime.now(),
      );

      if (!mounted) return;
      setState(() {
        _msgs.add(botMsg);
        _quickReplies = qr;
        _sending = false;
        _statusText = (mood != null && mood.isNotEmpty) ? mood : 'online';
      });
      await widget.state.saveHistory(widget.char.id, _msgs);
      _scrollToBottom();

      if (_voiceOn && botMsg.hasVoiceNote) {
        _playVoiceNote(botMsg);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _statusText = 'online';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim: $e')),
      );
    }
  }

  void _insertAsterisk() {
    HapticFeedback.selectionClick();
    final t = _ctrl.text;
    final sel = _ctrl.selection;
    final pos = sel.isValid ? sel.baseOffset : t.length;
    final next = '${t.substring(0, pos)}**${t.substring(pos)}';
    _ctrl.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: pos + 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    final ch = widget.char;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header (#chatview header)
            Container(
              padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
              decoration: BoxDecoration(
                color: c.bg,
                border: Border(bottom: BorderSide(color: c.line.withOpacity(0.7))),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_rounded, color: c.ink, size: 22),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CharacterDetailScreen(state: widget.state, char: ch),
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: c.line),
                      ),
                      child: CircleAvatar(
                        radius: 19,
                        backgroundColor: c.surface,
                        backgroundImage: NetworkImage(NeyhraApi.resolveUrl(ch.avatar)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CharacterDetailScreen(state: widget.state, char: ch),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ch.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: c.ink,
                            ),
                          ),
                          Text(
                            _statusText,
                            style: TextStyle(fontSize: 12, color: c.mut),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!ch.novoice)
                    IconButton(
                      tooltip: 'Voice Note Anime',
                      icon: Icon(
                        _voiceOn ? Icons.volume_up_rounded : Icons.volume_off_outlined,
                        color: _voiceOn ? c.accent : c.mut,
                        size: 21,
                      ),
                      onPressed: () {
                        setState(() => _voiceOn = !_voiceOn);
                        widget.state.setVoiceNoteEnabled(_voiceOn);
                      },
                    ),
                  IconButton(
                    tooltip: 'Mode Roleplay',
                    icon: Icon(
                      Icons.auto_stories_outlined,
                      color: _rpMode ? c.accent : c.mut,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _rpMode = !_rpMode),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert_rounded, color: c.mut, size: 21),
                    onSelected: (v) async {
                      if (v == 'clear') {
                        await widget.state.clearHistory(ch.id);
                        _initHistory();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'clear', child: Text('Hapus riwayat chat')),
                    ],
                  ),
                ],
              ),
            ),

            // Message list (#chatview #chat)
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                itemCount: _msgs.length + (_sending ? 1 : 0),
                itemBuilder: (_, idx) {
                  if (idx == _msgs.length) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                        child: Text(
                          '${ch.name} sedang mengetik...',
                          style: TextStyle(fontSize: 12.5, color: c.mut),
                        ),
                      ),
                    );
                  }
                  final m = _msgs[idx];
                  final isMe = m.role == 'user';
                  final prevSame = idx > 0 && _msgs[idx - 1].role == m.role;
                  final nextSame = idx < _msgs.length - 1 && _msgs[idx + 1].role == m.role;

                  final radius = BorderRadius.only(
                    topLeft: Radius.circular(!isMe && prevSame ? 7 : 20),
                    bottomLeft: Radius.circular(!isMe ? (nextSame ? 7 : 6) : 20),
                    topRight: Radius.circular(isMe && prevSame ? 7 : 20),
                    bottomRight: Radius.circular(isMe ? (nextSame ? 7 : 6) : 20),
                  );

                  final ts =
                      '${m.timestamp.hour.toString().padLeft(2, '0')}:${m.timestamp.minute.toString().padLeft(2, '0')}';

                  return Padding(
                    padding: EdgeInsets.only(top: prevSame ? 4 : 10),
                    child: Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.80,
                        ),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 7),
                          decoration: BoxDecoration(
                            color: isMe ? c.me : c.surface,
                            borderRadius: radius,
                            border: isMe
                                ? null
                                : Border.all(color: c.line.withOpacity(0.85)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Voice Note Bar (.vn)
                              if (!isMe && m.hasVoiceNote) ...[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: () => _playVoiceNote(m),
                                      child: Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: c.ink,
                                          shape: BoxShape.circle,
                                        ),
                                        child: _loadingAudio && _playingMsgId == m.id
                                            ? Padding(
                                                padding: const EdgeInsets.all(9),
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: c.bg,
                                                ),
                                              )
                                            : Icon(
                                                _playingMsgId == m.id
                                                    ? Icons.stop_rounded
                                                    : Icons.play_arrow_rounded,
                                                color: c.bg,
                                                size: 20,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Row(
                                      children: List.generate(14, (bar) {
                                        final h = 6.0 + ((bar * 7 + 5) % 16).toDouble();
                                        final active = _playingMsgId == m.id;
                                        return Container(
                                          width: 2.5,
                                          height: h,
                                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                          decoration: BoxDecoration(
                                            color: active ? c.accent : c.mut.withOpacity(0.55),
                                            borderRadius: BorderRadius.circular(2),
                                          ),
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Divider(height: 1, color: c.line),
                                const SizedBox(height: 6),
                              ],
                              Text(
                                m.text,
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 1.48,
                                  color: isMe ? c.meInk : c.ink,
                                ),
                              ),
                              if (m.jpText != null && m.jpText!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  m.jpText!,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    color: isMe ? c.meInk.withOpacity(0.7) : c.mut,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 4),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  ts,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: isMe ? c.meInk.withOpacity(0.6) : c.mut,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Quick Replies (#qrrow -> .qr-chip)
            if (_quickReplies.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
                  itemCount: _quickReplies.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 7),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _send(_quickReplies[i]),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      decoration: BoxDecoration(
                        color: c.bg,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(19),
                          topRight: Radius.circular(19),
                          bottomRight: Radius.circular(19),
                          bottomLeft: Radius.circular(6),
                        ),
                        border: Border.all(color: c.line),
                      ),
                      child: Text(
                        _quickReplies[i],
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.ink),
                      ),
                    ),
                  ),
                ),
              ),

            // Composer (#chatview footer — #starbtn + #inp + #send)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              color: c.bg,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // #starbtn
                  GestureDetector(
                    onTap: _insertAsterisk,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.line),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '*',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: c.mut,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // #inp
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44, maxHeight: 120),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(23),
                        border: Border.all(color: c.line),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        style: TextStyle(fontSize: 15, color: c.ink),
                        decoration: InputDecoration(
                          hintText: 'Tulis pesan...',
                          hintStyle: TextStyle(color: c.mut, fontSize: 15),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // #send
                  GestureDetector(
                    onTap: _sending ? null : () => _send(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.ink,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_upward_rounded,
                        color: c.bg,
                        size: 21,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
