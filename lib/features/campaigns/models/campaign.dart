class Campaign {
  final String id;
  final String title;
  final DateTime date;
  final String location;
  final List<String> participants;

  Campaign({
    required this.id,
    required this.title,
    required this.date,
    required this.location,
    required this.participants,
  });
}
