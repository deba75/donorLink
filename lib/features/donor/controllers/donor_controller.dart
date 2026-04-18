import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database_service.dart';
import '../../auth/models/blood_models.dart';
import '../../auth/models/user.dart';
import '../repository/donor_repository.dart';

// Donor repository provider
final donorRepositoryProvider = Provider<DonorRepository>((ref) {
  return DonorRepository();
});

// Database service provider
final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

// Donation history stream provider
final donationHistoryProvider =
    StreamProvider.family<List<DonationRecord>, String>((ref, donorUid) {
      final repository = ref.watch(donorRepositoryProvider);
      return repository.getDonationHistory(donorUid);
    });

// Upcoming donations stream provider
final upcomingDonationsProvider =
    StreamProvider.family<List<DonationRecord>, String>((ref, donorUid) {
      final repository = ref.watch(donorRepositoryProvider);
      return repository.getUpcomingDonations(donorUid);
    });

// Received blood requests stream provider
final receivedBloodRequestsProvider =
    StreamProvider.family<List<BloodRequest>, String>((ref, donorUid) {
      final databaseService = ref.watch(databaseServiceProvider);
      return databaseService.getReceivedBloodRequests(donorUid);
    });

// All hospitals stream provider
final allHospitalsProvider = StreamProvider<List<HospitalProfile>>((ref) {
  final repository = ref.watch(donorRepositoryProvider);
  return repository.getAllHospitals();
});

// Donor statistics future provider
final donorStatisticsProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, donorUid) {
      final repository = ref.watch(donorRepositoryProvider);
      return repository.getDonorStatistics(donorUid);
    });

// Donor controller for actions
final donorControllerProvider =
    StateNotifierProvider<DonorController, AsyncValue<void>>((ref) {
      final repository = ref.watch(donorRepositoryProvider);
      return DonorController(repository);
    });

class DonorController extends StateNotifier<AsyncValue<void>> {
  final DonorRepository _repository;

  DonorController(this._repository) : super(const AsyncValue.data(null));

  // Schedule a donation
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
    state = const AsyncValue.loading();
    try {
      final donationId = await _repository.scheduleDonation(
        donorUid: donorUid,
        donorName: donorName,
        bloodType: bloodType,
        hospitalUid: hospitalUid,
        hospitalName: hospitalName,
        scheduledDate: scheduledDate,
        location: location,
        notes: notes,
      );
      state = const AsyncValue.data(null);
      return donationId;
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to schedule donation: $e', stackTrace);
      return null;
    }
  }

  // Cancel a donation
  Future<void> cancelDonation(String donationId) async {
    state = const AsyncValue.loading();
    try {
      await _repository.cancelDonation(donationId);
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error('Failed to cancel donation: $e', stackTrace);
    }
  }
}
