import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/neyhra_theme.dart';

class BonusTab extends StatefulWidget {
  final AppState state;
  const BonusTab({super.key, required this.state});

  @override
  State<BonusTab> createState() => _BonusTabState();
}

class _BonusTabState extends State<BonusTab> {
  Map<String, dynamic> _bonus = {};
  List<Map<String, dynamic>> _quests = [];
  bool _loading = true;
  bool _claiming = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await Future.wait([
      widget.state.api.fetchBonus(token: widget.state.authToken),
      widget.state.api.fetchQuests(token: widget.state.authToken),
    ]);
    if (!mounted) return;
    setState(() {
      _bonus = res[0] as Map<String, dynamic>;
      _quests = res[1] as List<Map<String, dynamic>>;
      _loading = false;
    });
  }

  Future<void> _claim() async {
    if (!widget.state.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masuk dulu di tab Pengaturan untuk klaim bonus harian.')),
      );
      return;
    }
    setState(() => _claiming = true);
    final res = await widget.state.api.claimBonus(token: widget.state.authToken);
    if (!mounted) return;
    setState(() => _claiming = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text((res['message'] ?? res['error'] ?? 'Bonus diperbarui').toString())),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    final streak = _bonus['streak'] ?? 0;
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
              'Bonus & Misi',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.9, color: c.ink),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.ring),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.card_giftcard_rounded, color: c.accent, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Klaim Harian',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.ink),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: c.bg,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: c.ring),
                        ),
                        child: Text(
                          'Streak $streak hari',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.ink),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: _claiming ? null : _claim,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.ink,
                        foregroundColor: c.bg,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(_claiming ? 'Memproses...' : 'Klaim Bonus Hari Ini', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Misi Aktif',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.ink),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(strokeWidth: 2)))
            else if (_quests.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16)),
                child: Text('Masuk dengan akun Neyhra untuk melihat misi harian.', style: TextStyle(color: c.mut)),
              )
            else
              ..._quests.map((q) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: c.ring),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (q['title'] ?? q['name'] ?? 'Misi').toString(),
                                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: c.ink),
                              ),
                              if (q['desc'] != null) ...[
                                const SizedBox(height: 3),
                                Text(q['desc'].toString(), style: TextStyle(fontSize: 12.5, color: c.mut)),
                              ],
                            ],
                          ),
                        ),
                        if (q['reward'] != null)
                          Text(
                            '+${q['reward']}',
                            style: TextStyle(fontWeight: FontWeight.w800, color: c.accent),
                          ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
