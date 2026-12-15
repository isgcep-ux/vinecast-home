import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/m3u_parser.dart';
import '../services/playlist_store.dart';

class AddSourceScreen extends StatefulWidget {
  const AddSourceScreen({super.key});

  @override
  State<AddSourceScreen> createState() => _AddSourceScreenState();
}

class _AddSourceScreenState extends State<AddSourceScreen> {
  final _urlCtrl = TextEditingController();
  final _nameCtrl = TextEditingController(text: 'Ev Listem');
  final _store = PlaylistStore();
  bool _scanning = false;
  String? _msg;
  bool _saving = false;

  @override
  void dispose() {
    _urlCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveUrl(String url) async {
    final u = url.trim();
    if (u.isEmpty) {
      setState(() => _msg = 'URL boş olamaz.');
      return;
    }
    final ok = u.startsWith('http://') || u.startsWith('https://');
    if (!ok) {
      setState(() => _msg = 'URL http:// veya https:// ile başlamalı.');
      return;
    }
    setState(() {
      _saving = true;
      _msg = null;
    });
    try {
      await _store.saveSource(url: u, name: _nameCtrl.text);
      final channels = await _store.loadChannels(forceRefresh: true);
      if (!mounted) return;
      if (channels.isEmpty) {
        setState(() {
          _msg = 'Liste kaydedildi ama kanal bulunamadı. M3U formatını kontrol edin.';
          _saving = false;
        });
        return;
      }
      Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _msg = 'Kaydedilemedi: $e';
        _saving = false;
      });
    }
  }

  void _onDetect(BarcodeCapture cap) {
    final value = cap.barcodes.firstOrNull?.rawValue;
    if (value == null || value.isEmpty) return;
    setState(() {
      _urlCtrl.text = value.trim();
      _scanning = false;
      _msg = 'QR okundu. Kaydetmek için "Listeyi Kaydet"e basın.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141414),
        foregroundColor: Colors.white,
        title: const Text('Kaynak Ekle (M3U / QR)'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'M3U listesini URL ile yapıştırın veya QR kod tarayın.',
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
          const SizedBox(height: 16),
          _field(_nameCtrl, 'Liste adı', Icons.label_outline),
          const SizedBox(height: 12),
          _field(_urlCtrl, 'M3U URL (http/https)', Icons.link_rounded),
          if (_msg != null) ...[
            const SizedBox(height: 10),
            Text(_msg!, style: const TextStyle(color: Color(0xFFE0A84A))),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _ActionBtn(
                  icon: Icons.qr_code_scanner_rounded,
                  label: _scanning ? 'Taramayı Kapat' : 'QR Tara',
                  onTap: () => setState(() => _scanning = !_scanning),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionBtn(
                  icon: Icons.save_rounded,
                  label: _saving ? 'Kaydediliyor...' : 'Listeyi Kaydet',
                  primary: true,
                  onTap: _saving ? null : () => _saveUrl(_urlCtrl.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_scanning)
            Container(
              height: 280,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE0A84A)),
              ),
              clipBehavior: Clip.antiAlias,
              child: MobileScanner(onDetect: _onDetect),
            ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white12),
          const SizedBox(height: 12),
          const Text(
            'İpucu: M3U linkini telefonundan QR koda çevirip TV ekranında okutabilirsin. X96Q kumandasıyla URL alanına odaklanıp yapıştırma da desteklenir.',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, IconData icon) {
    return TextField(
      controller: c,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFFE0A84A)),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: const Color(0xFF1A1A1A),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2E2E2E)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0A84A), width: 1.5),
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  const _ActionBtn({required this.icon, required this.label, required this.onTap, this.primary = false});

  @override
  Widget build(BuildContext context) {
    return Focus(
      child: Builder(builder: (context) {
        final focused = Focus.of(context).hasFocus;
        final bg = primary ? const Color(0xFFE0A84A) : const Color(0xFF1E1E1E);
        final fg = primary ? Colors.black : Colors.white;
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: focused ? const Color(0xFFF2C46D) : bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: focused ? const Color(0xFFF2C46D) : const Color(0xFF3A3A3A), width: focused ? 2 : 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: focused ? Colors.black : fg, size: 20),
                const SizedBox(width: 8),
                Flexible(child: Text(label, style: TextStyle(color: focused ? Colors.black : fg, fontWeight: FontWeight.w700))),
              ],
            ),
          ),
        );
      }),
    );
  }
}
