import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/neyhra_theme.dart';

class SettingsTab extends StatefulWidget {
  final AppState state;
  const SettingsTab({super.key, required this.state});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _userCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  bool _isRegister = false;
  bool _authBusy = false;
  bool _codeBusy = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.state.userName;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCode() async {
    setState(() => _codeBusy = true);
    final msg = await widget.state.submitSecretCode(_codeCtrl.text);
    if (!mounted) return;
    setState(() => _codeBusy = false);
    _codeCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submitAuth() async {
    final u = _userCtrl.text.trim();
    final p = _passCtrl.text;
    if (u.isEmpty || p.isEmpty) return;
    setState(() => _authBusy = true);
    final err = _isRegister
        ? await widget.state.register(u, p, _nameCtrl.text.trim().isEmpty ? u : _nameCtrl.text.trim())
        : await widget.state.login(u, p);
    if (!mounted) return;
    setState(() => _authBusy = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    } else {
      _passCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Berhasil masuk!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = NeyhraColors.of(context);
    final st = widget.state;

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 145),
        children: [
          Text(
            'Pengaturan',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.9, color: c.ink),
          ),
          const SizedBox(height: 16),

          // 1. Tampilan & Obrolan
          _card(c, [
            _title('Tampilan & Obrolan', c),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Mode Gelap', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink)),
              value: st.themeMode == ThemeMode.dark,
              activeColor: c.accent,
              onChanged: (v) => st.setTheme(v ? ThemeMode.dark : ThemeMode.light),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Mode Roleplay (RP) Default', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink)),
              value: st.rpDefault,
              activeColor: c.accent,
              onChanged: st.setRpDefault,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Voice Note Karakter Anime', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink)),
              subtitle: Text('Putar suara otomatis via /api/tts', style: TextStyle(fontSize: 12, color: c.mut)),
              value: st.voiceNoteEnabled,
              activeColor: c.accent,
              onChanged: st.setVoiceNoteEnabled,
            ),
            const SizedBox(height: 6),
            Text('Bahasa Voice Note', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.mut)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: const [
                ('ja', 'JP'),
                ('id', 'ID'),
                ('en', 'EN'),
                ('ko', 'KO'),
                ('zh', 'ZH'),
              ].map((pair) {
                final on = st.voiceLang == pair.$1;
                return ChoiceChip(
                  label: Text(pair.$2),
                  selected: on,
                  selectedColor: c.ink,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: on ? c.bg : c.ink,
                  ),
                  onSelected: (_) => st.setVoiceLang(pair.$1),
                );
              }).toList(),
            ),
          ]),
          const SizedBox(height: 14),

          // 2. Kode Rahasia & Voice Code
          _card(c, [
            _title('Kode Rahasia & Voice Code', c),
            const SizedBox(height: 6),
            Text(
              'Masukkan kode rahasia (Dev/Lorka, Media, Call, Catur, Grup) atau Voice Code untuk mengaktifkan fitur tersembunyi.',
              style: TextStyle(fontSize: 12.5, color: c.mut, height: 1.4),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codeCtrl,
                    style: TextStyle(color: c.ink, fontSize: 14.5),
                    decoration: InputDecoration(
                      hintText: 'Masukkan kode...',
                      hintStyle: TextStyle(color: c.mut),
                      filled: true,
                      fillColor: c.bg,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: c.line),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _codeBusy ? null : _submitCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.ink,
                    foregroundColor: c.bg,
                    minimumSize: const Size(74, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_codeBusy ? '...' : 'Buka', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (st.voiceUnlocked) _badge('Voice Note', c),
                if (st.devUnlocked) _badge('Dev Mode', c),
                if (st.mediaUnlocked) _badge('Media', c),
                if (st.callUnlocked) _badge('Call', c),
                if (st.chessUnlocked) _badge('Catur', c),
                if (st.groupUnlocked) _badge('Grup', c),
              ],
            ),
          ]),

          // 3. Mode Dev (Lorka)
          if (st.devUnlocked) ...[
            const SizedBox(height: 14),
            _card(c, [
              _title('Mode Dev (Lorka Engine)', c),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Gunakan Engine Lorka', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: c.ink)),
                value: st.useLorka,
                activeColor: c.accent,
                onChanged: (v) => st.setLorka(v),
              ),
              if (st.lorkaModels.isNotEmpty)
                DropdownButtonFormField<String>(
                  value: st.lorkaModels.contains(st.lorkaModel) ? st.lorkaModel : st.lorkaModels.first,
                  dropdownColor: c.surface,
                  decoration: InputDecoration(
                    labelText: 'Model Lorka',
                    filled: true,
                    fillColor: c.bg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: st.lorkaModels
                      .map((m) => DropdownMenuItem(value: m, child: Text(m, style: TextStyle(color: c.ink))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) st.setLorka(st.useLorka, model: v);
                  },
                ),
            ]),
          ],
          const SizedBox(height: 14),

          // 4. Nama Panggilan & Akun Neyhra
          _card(c, [
            _title('Akun & Profil', c),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    style: TextStyle(color: c.ink, fontSize: 14.5),
                    decoration: InputDecoration(
                      labelText: 'Nama panggilan',
                      filled: true,
                      fillColor: c.bg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    st.setUserName(_nameCtrl.text);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nama disimpan!')));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c.ink,
                    foregroundColor: c.bg,
                    minimumSize: const Size(74, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Simpan'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (st.isLoggedIn) ...[
              Row(
                children: [
                  Icon(Icons.verified_user_rounded, color: c.ok, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Masuk sebagai ${st.userName} (${st.coins} Coin · ${st.gems} Gems)',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.ink),
                    ),
                  ),
                  TextButton(
                    onPressed: st.logout,
                    child: Text('Keluar', style: TextStyle(color: c.rec, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ] else ...[
              TextField(
                controller: _userCtrl,
                style: TextStyle(color: c.ink),
                decoration: InputDecoration(
                  hintText: 'Username',
                  filled: true,
                  fillColor: c.bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                style: TextStyle(color: c.ink),
                decoration: InputDecoration(
                  hintText: 'Password',
                  filled: true,
                  fillColor: c.bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _authBusy ? null : _submitAuth,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.accent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(_authBusy ? '...' : (_isRegister ? 'Daftar Akun' : 'Masuk')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() => _isRegister = !_isRegister),
                    child: Text(_isRegister ? 'Punya akun?' : 'Daftar'),
                  ),
                ],
              ),
            ],
          ]),
        ],
      ),
    );
  }

  Widget _card(NeyhraColors c, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.ring),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _title(String text, NeyhraColors c) {
    return Text(
      text,
      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: c.ink),
    );
  }

  Widget _badge(String text, NeyhraColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.accent.withOpacity(0.16),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: c.accent.withOpacity(0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.accent),
      ),
    );
  }
}
