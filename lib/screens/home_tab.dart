import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/neyhra_api.dart';
import '../state/app_state.dart';
import '../theme/neyhra_theme.dart';
import '../widgets/dot_grid_bg.dart';
import 'character_detail_screen.dart';
import 'chat_screen.dart';
import 'global_chat_screen.dart';

class HomeTab extends StatefulWidget {
  final AppState state;
  const HomeTab({super.key, required this.state});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _query = '';
  String _filter = 'Semua';

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  List<CharacterItem> _filtered(List<CharacterItem> all) {
    return all.where((ch) {
      if (_filter == 'Voice' && ch.novoice) return false;
      if (_filter == 'Komunitas' && !ch.custom) return false;
      if (_filter == 'Resmi' && ch.custom) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return ch.name.toLowerCase().contains(q) ||
            ch.tagline.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  void _openDetail(CharacterItem ch) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, a, __) => CharacterDetailScreen(state: widget.state, char: ch),
        transitionsBuilder: (_, a, __, child) {
          final curve = CurvedAnimation(parent: a, curve: NeyhraMotion.ease);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curve),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  void _openChat(CharacterItem ch) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(state: widget.state, char: ch),
      ),
    );
  }

  void _openGlobalChat() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GlobalChatScreen(state: widget.state),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    final st = widget.state;
    final filtered = _filtered(st.chars);
    final recentChars = st.recentCharIds
        .map(st.findChar)
        .whereType<CharacterItem>()
        .toList();

    return DotGridBackground(
      child: RefreshIndicator(
        color: c.ink,
        backgroundColor: c.surface,
        onRefresh: st.loadChars,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            // Top bar (.m-top)
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      // .m-brand
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/icon.png',
                          width: 30,
                          height: 30,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.ink,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'N',
                              style: TextStyle(
                                color: c.bg,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Text(
                        'neyhra chat',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.68,
                          color: c.ink,
                        ),
                      ),
                      const Spacer(),
                      // .m-wallet
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: c.soft,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: c.ring),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.monetization_on_outlined, size: 14, color: c.ink),
                            const SizedBox(width: 4),
                            Text(
                              st.isLoggedIn ? '${st.coins}' : '–',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.diamond_outlined, size: 14, color: c.accent),
                            const SizedBox(width: 3),
                            Text(
                              st.isLoggedIn ? '${st.gems}' : '–',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      // .m-online
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: c.soft,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: c.ring),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: c.ok,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${st.onlineCount}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Hero Greeting (#mtitle.greet + .m-pills -> Chat global pill)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, ${st.userName}.',
                      style: TextStyle(
                        fontSize: 31,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.35,
                        height: 1.06,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Mau ngobrol sama siapa hari ini?',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.15,
                        color: c.mut,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // .m-set pill button: Chat global
                    GestureDetector(
                      onTap: _openGlobalChat,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(13, 10, 16, 10),
                        decoration: BoxDecoration(
                          color: c.soft,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: c.ring),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.public_rounded, size: 17, color: c.ink),
                            const SizedBox(width: 8),
                            Text(
                              'Chat global',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(Icons.arrow_forward_rounded, size: 15, color: c.mut),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Search box (.srch — 52px height, 16px radius)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: NeyhraMotion.ease,
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: _searchFocus.hasFocus ? c.bg : c.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _searchFocus.hasFocus ? c.ink : c.ring,
                      width: _searchFocus.hasFocus ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      AnimatedRotation(
                        duration: const Duration(milliseconds: 300),
                        curve: NeyhraMotion.ease,
                        turns: _searchFocus.hasFocus ? -0.022 : 0.0,
                        child: Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: _searchFocus.hasFocus ? c.ink : c.mut,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          focusNode: _searchFocus,
                          onChanged: (v) => setState(() => _query = v.trim()),
                          style: TextStyle(fontSize: 14.5, color: c.ink),
                          decoration: InputDecoration(
                            hintText: 'Cari karakter...',
                            hintStyle: TextStyle(color: c.mut, fontSize: 14.5),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      if (_query.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          child: Icon(Icons.close_rounded, size: 18, color: c.mut),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // Lanjut ngobrol (.b-cont -> .b-cc)
            if (recentChars.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                  child: Text(
                    'Lanjut ngobrol',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: c.ink,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: recentChars.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final ch = recentChars[i];
                      return GestureDetector(
                        onTap: () => _openChat(ch),
                        onLongPress: () => _openDetail(ch),
                        child: Container(
                          width: 196,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: c.ring),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.network(
                                  NeyhraApi.resolveUrl(ch.avatar),
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 52,
                                    height: 52,
                                    color: c.line,
                                    child: Icon(Icons.person, color: c.mut),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ch.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: c.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      ch.tagline.isNotEmpty ? ch.tagline : 'Lanjutkan obrolan',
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
              ),
            ],

            // Filter chips (.b-chip)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Semua', 'Resmi', 'Voice', 'Komunitas'].map((label) {
                      final on = _filter == label;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _filter = label),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: NeyhraMotion.ease,
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                            decoration: BoxDecoration(
                              color: on ? c.ink : Colors.transparent,
                              borderRadius: BorderRadius.circular(99),
                              border: on ? null : Border.all(color: c.ring),
                            ),
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: on ? c.bg : c.ink,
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

            // Section header (.b-head + #allcount)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                child: Row(
                  children: [
                    Text(
                      'Semua karakter',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.54,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                      decoration: BoxDecoration(
                        color: c.soft,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: c.ring),
                      ),
                      child: Text(
                        '${filtered.length}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.mut,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Loading / Error / Character Grid (.b-tile -> .b-av 22px radius)
            if (st.loadingChars)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 136),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (_, __) => Container(
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    childCount: 6,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.74,
                  ),
                ),
              )
            else if (st.charsError != null && filtered.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 40, 24, 140),
                  child: Column(
                    children: [
                      Text(
                        'Gagal memuat karakter',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.ink),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: st.loadChars,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: c.ink,
                          foregroundColor: c.bg,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 136),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, idx) {
                      final ch = filtered[idx];
                      final stat = st.charStats[ch.id] ?? const CharStat();
                      return _CharacterCard(
                        char: ch,
                        stat: stat,
                        onTap: () => _openDetail(ch),
                      );
                    },
                    childCount: filtered.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.74,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CharacterCard extends StatelessWidget {
  final CharacterItem char;
  final CharStat stat;
  final VoidCallback onTap;

  const _CharacterCard({
    required this.char,
    required this.stat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: 'char_av_${char.id}',
              child: Image.network(
                NeyhraApi.resolveUrl(char.avatar),
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.5),
                errorBuilder: (_, __, ___) => Container(
                  color: c.surface,
                  child: Icon(Icons.person_outline, size: 40, color: c.mut),
                ),
              ),
            ),
            // .b-front exact gradient
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  stops: [0.0, 0.45, 0.85],
                  colors: [
                    Color(0xD6000000),
                    Color(0x7A000000),
                    Color(0x00000000),
                  ],
                ),
              ),
            ),
            // .b-av::before subtle inner ring
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color(0x38808080),
                  width: 1,
                ),
              ),
            ),
            // Top-right voice badge
            if (!char.novoice)
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.graphic_eq_rounded, size: 13, color: Colors.white),
                ),
              ),
            // Bottom info (.b-fn, .b-ft, .b-fs)
            Positioned(
              left: 13,
              right: 13,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    char.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.48,
                      color: Colors.white,
                    ),
                  ),
                  if (char.tagline.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      char.tagline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                        color: Colors.white.withOpacity(0.76),
                      ),
                    ),
                  ],
                  if (stat.likes > 0 || stat.comments > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.favorite_rounded, size: 12, color: Colors.white.withOpacity(0.8)),
                        const SizedBox(width: 3),
                        Text(
                          '${stat.likes}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withOpacity(0.85),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Icon(Icons.chat_bubble_rounded, size: 11, color: Colors.white.withOpacity(0.75)),
                        const SizedBox(width: 3),
                        Text(
                          '${stat.comments}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withOpacity(0.85),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
