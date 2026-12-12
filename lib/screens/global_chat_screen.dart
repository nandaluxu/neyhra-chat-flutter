import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/neyhra_api.dart';
import '../state/app_state.dart';
import '../theme/neyhra_theme.dart';

class GlobalChatScreen extends StatefulWidget {
  final AppState state;
  const GlobalChatScreen({super.key, required this.state});

  @override
  State<GlobalChatScreen> createState() => _GlobalChatScreenState();
}

class _GlobalChatScreenState extends State<GlobalChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();
  List<GlobalChatMsg> _msgs = [];
  bool _loading = true;
  bool _sending = false;
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    _load();
    _poller = Timer.periodic(const Duration(seconds: 6), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _poller?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final list = await widget.state.api.fetchGlobalChat(
      widget.state.userName,
      token: widget.state.authToken,
    );
    if (!mounted) return;
    setState(() {
      _msgs = list;
      _loading = false;
    });
    if (!silent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });
    }
  }

  Future<void> _send() async {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty || _sending) return;
    _ctrl.clear();
    setState(() => _sending = true);
    final ok = await widget.state.api.sendGlobalChat(
      txt,
      token: widget.state.authToken,
      guestName: widget.state.userName,
    );
    if (mounted) {
      setState(() => _sending = false);
      if (ok) {
        await _load();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengirim pesan ke Chat Global.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chat Global',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.ink),
            ),
            Text(
              '${widget.state.onlineCount} online',
              style: TextStyle(fontSize: 12, color: c.ok, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: c.line),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                  : _msgs.isEmpty
                      ? Center(
                          child: Text('Belum ada pesan di Chat Global.', style: TextStyle(color: c.mut)),
                        )
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                          itemCount: _msgs.length,
                          itemBuilder: (_, i) {
                            final m = _msgs[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Align(
                                alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: MediaQuery.of(context).size.width * 0.80,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(13, 9, 13, 8),
                                    decoration: BoxDecoration(
                                      color: m.mine ? c.me : c.surface,
                                      borderRadius: BorderRadius.circular(18),
                                      border: m.mine ? null : Border.all(color: c.line),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        if (!m.mine)
                                          Padding(
                                            padding: const EdgeInsets.only(bottom: 3),
                                            child: Text(
                                              m.author,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: c.accent,
                                              ),
                                            ),
                                          ),
                                        Text(
                                          m.text,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            height: 1.4,
                                            color: m.mine ? c.meInk : c.ink,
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
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: c.bg,
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(23),
                        border: Border.all(color: c.line),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        onSubmitted: (_) => _send(),
                        style: TextStyle(fontSize: 15, color: c.ink),
                        decoration: InputDecoration(
                          hintText: 'Tulis ke Chat Global...',
                          hintStyle: TextStyle(color: c.mut),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sending ? null : _send,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: c.ink, shape: BoxShape.circle),
                      child: Icon(Icons.arrow_upward_rounded, color: c.bg, size: 21),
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
