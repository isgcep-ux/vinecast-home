import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/channel.dart';
import 'm3u_parser.dart';

class PlaylistStore {
  static const _kUrl = 'playlist_url';
  static const _kCache = 'playlist_cache';
  static const _kName = 'playlist_name';
  // Varsayilan kaynak: kullanici kendi M3U URL'sini Kaynak Ekle ekranindan girer.
  static const defaultUrl = '';
  static const defaultName = 'VineCast Ev Ağı';

  Future<String?> getSavedUrl() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getString(_kUrl);
    if (v == null || v.isEmpty) {
      await p.setString(_kUrl, defaultUrl);
      await p.setString(_kName, defaultName);
      return defaultUrl;
    }
    return v;
  }

  Future<String> getSavedName() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kName) ?? defaultName;
  }

  Future<void> saveSource({required String url, String name = 'Listem'}) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kUrl, url.trim());
    await p.setString(_kName, name.trim().isEmpty ? 'Listem' : name.trim());
  }

  Future<List<Channel>> loadChannels({bool forceRefresh = false}) async {
    final p = await SharedPreferences.getInstance();
    var url = p.getString(_kUrl);
    if (url == null || url.isEmpty) {
      if (defaultUrl.isEmpty) return _demoChannels();
      url = defaultUrl;
      await p.setString(_kUrl, defaultUrl);
      await p.setString(_kName, defaultName);
    }

    if (!forceRefresh) {
      final cached = p.getString(_kCache);
      if (cached != null && cached.isNotEmpty) {
        final parsed = M3uParser.parse(cached);
        if (parsed.isNotEmpty) return parsed;
      }
    }

    try {
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        await p.setString(_kCache, res.body);
        final parsed = M3uParser.parse(res.body);
        if (parsed.isNotEmpty) return parsed;
      }
    } catch (_) {
      final cached = p.getString(_kCache);
      if (cached != null && cached.isNotEmpty) {
        final parsed = M3uParser.parse(cached);
        if (parsed.isNotEmpty) return parsed;
      }
    }
    return _demoChannels();
  }

  Future<List<Channel>> loadFromRaw(String raw, {String? sourceName}) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kCache, raw);
    if (sourceName != null) await p.setString(_kName, sourceName);
    final parsed = M3uParser.parse(raw);
    return parsed.isNotEmpty ? parsed : _demoChannels();
  }

  static List<Channel> _demoChannels() => const [
        Channel(
          name: 'TRT 1',
          url: 'https://tv-trt1.medya.trt.com.tr/master.m3u8',
          group: 'Ulusal',
          logo: 'https://upload.wikimedia.org/wikipedia/commons/thumb/8/85/TRT_1_logo_%282021-%29.svg/512px-TRT_1_logo_%282021-%29.svg.png',
        ),
        Channel(
          name: 'TRT Haber',
          url: 'https://tv-trthaber.medya.trt.com.tr/master.m3u8',
          group: 'Haber',
          logo: 'https://upload.wikimedia.org/wikipedia/commons/thumb/7/72/TRT_Haber_Eyl%C3%BCl_2020_Logo.svg/512px-TRT_Haber_Eyl%C3%BCl_2020_Logo.svg.png',
        ),
        Channel(
          name: 'TRT Spor',
          url: 'https://tv-trtspor1.medya.trt.com.tr/master.m3u8',
          group: 'Spor',
          logo: 'https://upload.wikimedia.org/wikipedia/commons/thumb/9/92/TRT_Spor_logo_%282022%29.svg/512px-TRT_Spor_logo_%282022%29.svg.png',
        ),
        Channel(
          name: 'TRT Cocuk',
          url: 'https://tv-trtcocuk.medya.trt.com.tr/master.m3u8',
          group: 'Cocuk',
          logo: 'https://upload.wikimedia.org/wikipedia/commons/thumb/1/1a/TRT_%C3%87ocuk_logo_%282021%29.svg/512px-TRT_%C3%87ocuk_logo_%282021%29.svg.png',
        ),
      ];
}
