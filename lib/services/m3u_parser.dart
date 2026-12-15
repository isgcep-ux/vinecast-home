import '../models/channel.dart';

class M3uParser {
  static List<Channel> parse(String content) {
    final lines = content.split(RegExp(r'\r?\n'));
    final List<Channel> out = [];
    String? name;
    String? logo;
    String group = 'Genel';

    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#EXTINF')) {
        name = _attr(line, 'tvg-name') ?? line.split(',').last.trim();
        logo = _attr(line, 'tvg-logo');
        group = _attr(line, 'group-title') ?? 'Genel';
        if (name.isEmpty) name = 'Kanal';
      } else if (line.startsWith('#')) {
        continue;
      } else {
        final lower = line.toLowerCase();
        final isUrl = lower.startsWith('http://') ||
            lower.startsWith('https://') ||
            lower.startsWith('rtsp://') ||
            lower.startsWith('rtmp://');
        if (isUrl) {
          out.add(Channel(
            name: name?.isNotEmpty == true ? name! : 'Kanal ${out.length + 1}',
            url: line,
            logo: (logo != null && logo.isNotEmpty) ? logo : null,
            group: group.isNotEmpty ? group : 'Genel',
          ));
          name = null;
          logo = null;
          group = 'Genel';
        }
      }
    }
    return out;
  }

  static String? _attr(String line, String key) {
    final re = RegExp('$key="([^"]*)"', caseSensitive: false);
    final m = re.firstMatch(line);
    return m?.group(1)?.trim();
  }
}
