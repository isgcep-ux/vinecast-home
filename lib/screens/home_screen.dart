import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/channel.dart';
import '../services/playlist_store.dart';
import '../widgets/channel_card.dart';
import 'add_source_screen.dart';
import 'player_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _store = PlaylistStore();
  List<Channel> _channels = [];
  String _group = 'Tümü';
  bool _loading = true;
  String _sourceName = 'VineCast Ev Ağı';
  String? _sourceUrl;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    setState(() => _loading = true);
    final channels = await _store.loadChannels(forceRefresh: refresh);
    final name = await _store.getSavedName();
    final url = await _store.getSavedUrl();
    setState(() {
      _channels = channels;
      _sourceName = name;
      _sourceUrl = url;
      _loading = false;
      final groups = _groups();
      if (!_groupExists(_group, groups)) _group = 'Tümü';
    });
  }

  List<String> _groups() {
    final g = <String>{};
    for (final c in _channels) {
      if (c.group.trim().isNotEmpty) g.add(c.group.trim());
    }
    final list = g.toList()..sort();
    return ['Tümü', ...list];
  }

  bool _groupExists(String value, List<String> groups) => groups.contains(value);

  List<Channel> get _visible {
    if (_group == 'Tümü') return _channels;
    return _channels.where((c) => c.group == _group).toList();
  }

  void _openPlayer(Channel c) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => PlayerScreen(channel: c)));
  }

  Future<void> _openAddSource() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddSourceScreen()),
    );
    if (changed == true) _load(refresh: true);
  }

  void _showQr() {
    final url = _sourceUrl;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF181818),
        title: const Text('Listeyi Paylaş (QR)', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (url != null && url.isNotEmpty)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(10),
                  child: QrImageView(data: url, size: 240, backgroundColor: Colors.white),
                )
              else
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Henüz M3U URL kaydedilmedi.', style: TextStyle(color: Colors.white70)),
                ),
              const SizedBox(height: 12),
              Text(
                url ?? 'Kaynak eklemek için "Kaynak Ekle" kullanın.',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups();
    final visible = _visible;
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildGroupBar(groups),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFE0A84A)))
                  : visible.isEmpty
                      ? const Center(child: Text('Kanal bulunamadı.', style: TextStyle(color: Colors.white70)))
                      : _buildGrid(visible),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE0A84A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.hub_rounded, color: Colors.black),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('VineCast Ev Ağı', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                Text(_sourceName, style: const TextStyle(color: Colors.white54, fontSize: 13)),
              ],
            ),
          ),
          _HeaderBtn(icon: Icons.qr_code_2_rounded, label: 'QR Paylaş', onTap: _showQr),
          const SizedBox(width: 10),
          _HeaderBtn(icon: Icons.playlist_add_rounded, label: 'Kaynak Ekle', onTap: _openAddSource),
          const SizedBox(width: 10),
          _HeaderBtn(icon: Icons.refresh_rounded, label: 'Yenile', onTap: () => _load(refresh: true)),
        ],
      ),
    );
  }

  Widget _buildGroupBar(List<String> groups) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: groups.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final g = groups[i];
          final selected = g == _group;
          return Focus(
            child: Builder(builder: (context) {
              final focused = Focus.of(context).hasFocus;
              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => _group = g),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFE0A84A) : (focused ? const Color(0xFF333333) : const Color(0xFF1A1A1A)),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: focused ? const Color(0xFFF2C46D) : (selected ? const Color(0xFFE0A84A) : const Color(0xFF333333))),
                  ),
                  child: Text(
                    g,
                    style: TextStyle(color: selected || focused ? (selected ? Colors.black : Colors.white) : Colors.white70, fontWeight: FontWeight.w700),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }

  Widget _buildGrid(List<Channel> visible) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      int cross = 5;
      if (w < 600) cross = 2;
      else if (w < 900) cross = 3;
      else if (w < 1300) cross = 4;
      return GridView.builder(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cross,
          childAspectRatio: 1.05,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
        ),
        itemCount: visible.length,
        itemBuilder: (context, i) => ChannelCard(
          channel: visible[i],
          autofocus: i == 0,
          onTap: () => _openPlayer(visible[i]),
        ),
      );
    });
  }
}

class _HeaderBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _HeaderBtn({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Focus(
      child: Builder(builder: (context) {
        final focused = Focus.of(context).hasFocus;
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: focused ? const Color(0xFFE0A84A) : const Color(0xFF1C1C1C),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: focused ? const Color(0xFFE0A84A) : const Color(0xFF333333)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 18, color: focused ? Colors.black : Colors.white),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: focused ? Colors.black : Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
          ),
        );
      }),
    );
  }
}
