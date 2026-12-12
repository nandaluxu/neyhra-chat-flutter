import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/neyhra_api.dart';
import '../state/app_state.dart';
import '../theme/neyhra_theme.dart';
import 'chat_screen.dart';

class CharacterDetailScreen extends StatefulWidget {
  final AppState state;
  final CharacterItem char;
  const CharacterDetailScreen({super.key, required this.state, required this.char});

  @override
  State<CharacterDetailScreen> createState() => _CharacterDetailScreenState();
}

class _CharacterDetailScreenState extends State<CharacterDetailScreen> {
  int _tab = 0; // 0: Info, 1: Story, 2: Komentar, 3: Galeri
  bool _liked = false;
  int _likes = 0;
  int _commentCount = 0;
  String _story = '';
  List<CharComment> _comments = [];
  List<String> _gallery = [];
  bool _loading = true;
  bool _sendingComment = false;
  final TextEditingController _commentCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final stat = widget.state.charStats[widget.char.id];
    if (stat != null) {
      _likes = stat.likes;
      _commentCount = stat.comments;
    }
    _loadAll();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    final api = widget.state.api;
    final tok = widget.state.authToken;
    final id = widget.char.id;
    final results = await Future.wait([
      api.fetchCharSocial(id, token: tok),
      api.fetchCharStory(id, token: tok),
      api.fetchCharComments(id, token: tok),
      api.fetchCharGallery(id, token: tok),
    ]);
    if (!mounted) return;
    final social = results[0] as Map<String, dynamic>;
    setState(() {
      _liked = social['liked'] == true;
      if (social['likes'] != null) {
        _likes = int.tryParse(social['likes'].toString()) ?? _likes;
      }
      _story = results[1] as String;
      _comments = results[2] as List<CharComment>;
      _commentCount = _comments.length;
      _gallery = results[3] as List<String>;
      _loading = false;
    });
  }

  Future<void> _toggleLike() async {
    if (!widget.state.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masuk dulu di Pengaturan untuk menyukai karakter.')),
      );
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      _liked = !_liked;
      _likes += _liked ? 1 : -1;
    });
    try {
      final res = await widget.state.api.toggleCharLike(widget.char.id, token: widget.state.authToken);
      if (mounted && res['likes'] != null) {
        setState(() {
          _liked = res['liked'] == true;
          _likes = int.tryParse(res['likes'].toString()) ?? _likes;
        });
      }
    } catch (_) {}
  }

  Future<void> _sendComment() async {
    final txt = _commentCtrl.text.trim();
    if (txt.isEmpty || _sendingComment) return;
    if (!widget.state.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masuk dulu di Pengaturan untuk menulis komentar.')),
      );
      return;
    }
    setState(() => _sendingComment = true);
    final ok = await widget.state.api.postCharComment(
      widget.char.id,
      txt,
      token: widget.state.authToken,
    );
    if (mounted) {
      setState(() => _sendingComment = false);
      if (ok) {
        _commentCtrl.clear();
        final refreshed = await widget.state.api.fetchCharComments(
          widget.char.id,
          token: widget.state.authToken,
        );
        if (mounted) {
          setState(() {
            _comments = refreshed;
            _commentCount = refreshed.length;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    final ch = widget.char;
    final related = widget.state.chars.where((x) => x.id != ch.id).take(8).toList();
    final coverH = MediaQuery.of(context).size.height * 0.50;

    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(
        children: [
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // 1. Full-bleed Hero Cover (.cd-cover mobile)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: coverH.clamp(300.0, 440.0),
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: 'char_av_${ch.id}',
                        child: Image.network(
                          NeyhraApi.resolveUrl(ch.avatar),
                          fit: BoxFit.cover,
                          alignment: const Alignment(0, -0.55),
                          errorBuilder: (_, __, ___) => Container(color: c.surface),
                        ),
                      ),
                      // Top gradient (.cd-cover::before)
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 96,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x57000000), Colors.transparent],
                            ),
                          ),
                        ),
                      ),
                      // Bottom seamless fade into --bg (.cd-cover::after)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        height: 170,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [c.bg.withOpacity(0.0), c.bg],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Title overlapping cover (.cd-head margin-top: -40px)
              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -34),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ch.name,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.56,
                            height: 1.15,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 14,
                          runSpacing: 4,
                          children: [
                            _metaPair('Pembuat', ch.creator, c),
                            if (ch.gender.isNotEmpty) _metaPair('Gender', ch.gender, c),
                            _metaPair('Voice', ch.novoice ? 'Tidak ada' : 'Tersedia', c),
                          ],
                        ),
                        if (ch.tagline.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            ch.tagline,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: c.mut,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // 3. Stat Card (.cd-stat)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.favorite_rounded, size: 17, color: _liked ? c.accent : c.ink),
                                  const SizedBox(width: 6),
                                  Text(
                                    '$_likes suka',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$_commentCount komentar',
                                style: TextStyle(fontSize: 13, color: c.mut),
                              ),
                            ],
                          ),
                        ),
                        // .cd-like 40x40 circle
                        GestureDetector(
                          onTap: _toggleLike,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _liked ? c.accent : c.line,
                              ),
                            ),
                            child: Icon(
                              _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              size: 20,
                              color: _liked ? c.accent : c.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 4. Segmented Tabs (.cd-tabs)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: ['Info', 'Story', 'Komentar', 'Galeri']
                          .asMap()
                          .entries
                          .map((e) {
                        final on = _tab == e.key;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _tab = e.key),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              height: 38,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: on ? c.line : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                e.value,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: on ? c.ink : c.mut,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),

              // 5. Active Tab Pane (.cd-pane)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
                  child: _buildPane(c),
                ),
              ),

              // 6. Related Characters (.cd-rel -> .cd-rlist)
              if (related.isNotEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 26, 18, 12),
                        child: Text(
                          'Karakter lainnya',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                      SizedBox(
                        height: 238,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          itemCount: related.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (_, i) {
                            final r = related[i];
                            return GestureDetector(
                              onTap: () => Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => CharacterDetailScreen(state: widget.state, char: r),
                                ),
                              ),
                              child: Container(
                                width: 140,
                                decoration: BoxDecoration(
                                  color: c.surface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Image.network(
                                      NeyhraApi.resolveUrl(r.avatar),
                                      width: 140,
                                      height: 176,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 140,
                                        height: 176,
                                        color: c.line,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            r.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: c.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            r.tagline,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 12, color: c.mut),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 112)),
            ],
          ),

          // Floating Back Button (.cd-back mobile)
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 14,
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: ClipOval(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    width: 40,
                    height: 40,
                    color: Colors.black.withOpacity(0.42),
                    child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 21),
                  ),
                ),
              ),
            ),
          ),

          // Sticky Frosted Bottom CTA Bar (.cd-act)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    12,
                    18,
                    12 + MediaQuery.of(context).padding.bottom,
                  ),
                  decoration: BoxDecoration(
                    color: c.bg.withOpacity(0.86),
                    border: Border(top: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(state: widget.state, char: ch),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: c.accent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Obrolan',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(
                            text: '${NeyhraApi.baseUrl}/?char=${ch.id}',
                          ));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Link karakter disalin!')),
                          );
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.share_outlined, color: c.ink, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaPair(String k, String v, NeyhraColors c) {
    return RichText(
      text: TextSpan(
        style: TextStyle(fontSize: 13, color: c.mut),
        children: [
          TextSpan(text: '$k '),
          TextSpan(
            text: v,
            style: TextStyle(color: c.ink, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _secHeading(String title, NeyhraColors c) {
    return Container(
      padding: const EdgeInsets.only(left: 9),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: c.accent, width: 3)),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          height: 1.1,
          color: c.ink,
        ),
      ),
    );
  }

  Widget _buildPane(NeyhraColors c) {
    if (_tab == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _secHeading('Sapaan pembuka', c),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              widget.char.greeting.isNotEmpty
                  ? widget.char.greeting
                  : 'Halo! Yuk mulai ngobrol sekarang.',
              style: TextStyle(fontSize: 14, height: 1.6, color: c.mut),
            ),
          ),
          if (widget.char.voices.isNotEmpty) ...[
            const SizedBox(height: 20),
            _secHeading('Pilihan suara', c),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.char.voices.map((v) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    v.label,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.mut),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      );
    }

    if (_tab == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _secHeading('Cerita karakter', c),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: _loading
                ? const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)))
                : Text(
                    _story.isNotEmpty ? _story : 'Belum ada cerita tambahan untuk karakter ini.',
                    style: TextStyle(fontSize: 14, height: 1.65, color: c.mut),
                  ),
          ),
        ],
      );
    }

    if (_tab == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _secHeading('Komentar ($_commentCount)', c),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _commentCtrl,
                  maxLines: 2,
                  style: TextStyle(color: c.ink, fontSize: 14.5),
                  decoration: InputDecoration(
                    hintText: 'Tulis komentar tentang ${widget.char.name}...',
                    hintStyle: TextStyle(color: c.mut, fontSize: 14),
                    filled: true,
                    fillColor: c.bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: _sendingComment ? null : _sendComment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.accent,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                        minimumSize: const Size(80, 34),
                      ),
                      child: Text(_sendingComment ? '...' : 'Kirim'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_comments.isEmpty)
            Text('Belum ada komentar.', style: TextStyle(fontSize: 13.5, color: c.mut))
          else
            ..._comments.map((cm) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: c.line,
                        backgroundImage: cm.avatar.isNotEmpty
                            ? NetworkImage(NeyhraApi.resolveUrl(cm.avatar))
                            : null,
                        child: cm.avatar.isEmpty
                            ? Text(
                                cm.author.isNotEmpty ? cm.author[0].toUpperCase() : '?',
                                style: TextStyle(color: c.ink, fontSize: 13, fontWeight: FontWeight.w700),
                              )
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  cm.author,
                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.ink),
                                ),
                                const SizedBox(width: 8),
                                Text(cm.timeLabel, style: TextStyle(fontSize: 12, color: c.mut)),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(cm.text, style: TextStyle(fontSize: 14, height: 1.48, color: c.ink)),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
        ],
      );
    }

    // Tab 3: Galeri
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _secHeading('Galeri', c),
        const SizedBox(height: 10),
        if (_gallery.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12)),
            child: Text('Belum ada foto galeri.', style: TextStyle(fontSize: 14, color: c.mut)),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _gallery.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemBuilder: (_, i) {
              final url = NeyhraApi.resolveUrl(_gallery[i]);
              return GestureDetector(
                onTap: () => showDialog(
                  context: context,
                  builder: (_) => Dialog(
                    backgroundColor: Colors.black,
                    insetPadding: const EdgeInsets.all(12),
                    child: InteractiveViewer(child: Image.network(url)),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(url, fit: BoxFit.cover),
                ),
              );
            },
          ),
      ],
    );
  }
}
