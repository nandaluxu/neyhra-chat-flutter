import 'package:flutter/material.dart';
import '../services/neyhra_api.dart';
import '../state/app_state.dart';
import '../theme/neyhra_theme.dart';

class RankTab extends StatefulWidget {
  final AppState state;
  const RankTab({super.key, required this.state});

  @override
  State<RankTab> createState() => _RankTabState();
}

class _RankTabState extends State<RankTab> {
  List<Map<String, dynamic>> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await widget.state.api.fetchLeaderboard(token: widget.state.authToken);
    if (!mounted) return;
    setState(() {
      _list = res;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: c.ink,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
          children: [
            Text(
              'Peringkat',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.9, color: c.ink),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(28), child: CircularProgressIndicator(strokeWidth: 2)))
            else if (_list.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16)),
                child: Text('Data peringkat belum tersedia.', style: TextStyle(color: c.mut)),
              )
            else
              ..._list.asMap().entries.map((e) {
                final rank = e.key + 1;
                final u = e.value;
                final name = (u['name'] ?? u['username'] ?? 'User').toString();
                final av = (u['avatar'] ?? '').toString();
                final score = (u['xp'] ?? u['coins'] ?? u['level'] ?? '').toString();
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.ring),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          '#$rank',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: rank <= 3 ? c.accent : c.mut,
                          ),
                        ),
                      ),
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: c.line,
                        backgroundImage: av.isNotEmpty ? NetworkImage(NeyhraApi.resolveUrl(av)) : null,
                        child: av.isEmpty
                            ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: TextStyle(color: c.ink))
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: c.ink),
                        ),
                      ),
                      if (score.isNotEmpty)
                        Text(
                          score,
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.mut),
                        ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
