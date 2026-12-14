class KillFeedEntry {
  const KillFeedEntry({
    required this.id,
    required this.text,
    required this.at,
    this.isKill = false,
  });

  final String id;
  final String text;
  final DateTime at;
  final bool isKill;
}
