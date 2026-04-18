import 'package:cloud_firestore/cloud_firestore.dart';
import '../../auth/models/blood_models.dart';
import '../../auth/models/user.dart';

class DonorRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get donation history for a donor
  Stream<List<DonationRecord>> getDonationHistory(String donorUid) {
    return _firestore
        .collection('donation_records')
        .where('donorUid', isEqualTo: donorUid)
        .orderBy('donatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => DonationRecord.fromFirestore(doc))
              .toList(),
        );
  }

  // Get upcoming scheduled donations for a donor
  Stream<List<DonationRecord>> getUpcomingDonations(String donorUid) {
    final now = DateTime.now();
    return _firestore
        .collection('donation_records')
        .where('donorUid', isEqualTo: donorUid)
        .where('status', isEqualTo: 'scheduled')
        .snapshots()
        .map((snapshot) {
          final records = snapshot.docs
              .map((doc) => DonationRecord.fromFirestore(doc))
              .toList();
          // Filter for future dates and sort in memory to avoid complex index requirement
          final upcoming = records
              .where((record) => record.donatedAt.isAfter(now))
              .toList();
          upcoming.sort((a, b) => a.donatedAt.compareTo(b.donatedAt));
          return upcoming;
        });
  }

  // Get all hospitals
  Stream<List<HospitalProfile>> getAllHospitals() {
    return _firestore
        .collection('hospital_profiles')
        .where('isVerified', isEqualTo: true)
        .snapshots()
        .handleError((error) {
          print('Error fetching hospitals: $error');
        })
        .map(
          (snapshot) {
            try {
              return snapshot.docs
                  .map((doc) => HospitalProfile.fromFirestore(doc))
                  .toList();
            } catch (e) {
              print('Error parsing hospital data: $e');
              return <HospitalProfile>[];
            }
          },
        );
  }

  // Get donor statistics
  Future<Map<String, dynamic>> getDonorStatistics(String donorUid) async {
    try {
      final snapshot = await _firestore
          .collection('donation_records')
          .where('donorUid', isEqualTo: donorUid)
          .get();

      final donations = snapshot.docs
          .map((doc) => DonationRecord.fromFirestore(doc))
          .toList();

      final completedDonations = donations
          .where((d) => d.status == DonationStatus.completed)
          .toList();

      final lastDonation = completedDonations.isNotEmpty
          ? completedDonations.first.donatedAt
          : null;

      // Calculate eligibility (120 days = 4 months between donations)
      final canDonateAgain =
          lastDonation == null ||
          DateTime.now().difference(lastDonation).inDays >= 120;

      // Calculate next eligible date
      DateTime? nextEligibleDate;
      if (lastDonation != null && !canDonateAgain) {
        nextEligibleDate = lastDonation.add(const Duration(days: 120));
      }

      return {
        'totalDonations': completedDonations.length,
        'bloodDonated':
            '${(completedDonations.length * 0.5).toStringAsFixed(1)} Liter',
        'livesSaved':
            completedDonations.length *
            3, // Estimate: 1 donation can save up to 3 lives
        'lastDonationDate': lastDonation,
        'canDonateAgain': canDonateAgain,
        'nextEligibleDate': nextEligibleDate,
      };
    } catch (e) {
      print('Error getting donor statistics: $e');
      return {
        'totalDonations': 0,
        'bloodDonated': '0 Liter',
        'livesSaved': 0,
        'lastDonationDate': null,
        'canDonateAgain': true,
        'nextEligibleDate': null,
      };
    }
  }

  // Schedule a donation appointment
  Future<String?> scheduleDonation({
    required String donorUid,
    required String donorName,
    required BloodType bloodType,
    required String hospitalUid,
    required String hospitalName,
    required DateTime scheduledDate,
    required UserGeoPoint location,
    String? notes,
  }) async {
    try {
      final donation = DonationRecord(
        id: '',
        donorUid: donorUid,
        donorName: donorName,
        hospitalUid: hospitalUid,
        hospitalName: hospitalName,
        bloodType: bloodType,
        donatedAt: scheduledDate,
        donationLocation: location,
        status: DonationStatus.scheduled,
        notes: notes,
      );

      final docRef = await _firestore
          .collection('donation_records')
          .add(donation.toFirestore());

      return docRef.id;
    } catch (e) {
      print('Error scheduling donation: $e');
      return null;
    }
  }

  // Cancel a scheduled donation
  Future<void> cancelDonation(String donationId) async {
    try {
      await _firestore.collection('donation_records').doc(donationId).update({
        'status': DonationStatus.cancelled.toString().split('.').last,
      });
    } catch (e) {
      print('Error cancelling donation: $e');
      rethrow;
    }
  }

  // Delete a donation record (for cancelled appointments)
  Future<void> deleteDonation(String donationId) async {
    try {
      await _firestore.collection('donation_records').doc(donationId).delete();
    } catch (e) {
      print('Error deleting donation: $e');
      rethrow;
    }
  }

  // Complete a scheduled donation
  Future<void> completeDonation(String donationId, String donorUid) async {
    try {
      // Update the donation status to completed
      await _firestore.collection('donation_records').doc(donationId).update({
        'status': DonationStatus.completed.toString().split('.').last,
        'donatedAt': Timestamp.now(), // Update to actual completion time
      });

      // Update donor profile with last donation date
      await _firestore.collection('donor_profiles').doc(donorUid).update({
        'lastDonation': Timestamp.now(),
      });
    } catch (e) {
      print('Error completing donation: $e');
      rethrow;
    }
  }
}
