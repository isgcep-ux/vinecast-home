class Channel {
  final String name;
  final String url;
  final String? logo;
  final String group;

  const Channel({
    required this.name,
    required this.url,
    this.logo,
    this.group = 'Genel',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'url': url,
        'logo': logo,
        'group': group,
      };

  factory Channel.fromJson(Map<String, dynamic> j) => Channel(
        name: (j['name'] ?? '').toString(),
        url: (j['url'] ?? '').toString(),
        logo: j['logo']?.toString(),
        group: (j['group'] ?? 'Genel').toString(),
      );
}
