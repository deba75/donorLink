class Donation {
  final String id;
  final String donorId;
  final DateTime date;
  final DonationStatus status;
  final String hospitalId;

  Donation({
    required this.id,
    required this.donorId,
    required this.date,
    required this.status,
    required this.hospitalId,
  });
}

enum DonationStatus { pending, completed, cancelled }
