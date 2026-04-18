import 'dart:math' as Math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../features/auth/models/user.dart';
import '../features/auth/models/blood_models.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Test Firebase connection and permissions
  Future<Map<String, dynamic>> testFirebaseConnection() async {
    final result = <String, dynamic>{};

    try {
      // Test 1: Basic Firestore connection
      await _firestore.enableNetwork();
      result['firestore_connection'] = 'SUCCESS';

      // Test 2: Authentication status
      final user = FirebaseAuth.instance.currentUser;
      result['user_authenticated'] = user != null;
      result['user_id'] = user?.uid;
      result['user_email'] = user?.email;

      if (user != null) {
        // Test 3: Read user document
        try {
          final userDoc = await _firestore
              .collection('users')
              .doc(user.uid)
              .get();
          result['user_doc_exists'] = userDoc.exists;
          result['user_doc_data'] = userDoc.data();
        } catch (e) {
          result['user_doc_error'] = e.toString();
        }

        // Test 4: Write permission test
        try {
          await _firestore
              .collection('connection_test')
              .doc('test_${user.uid}')
              .set({
                'timestamp': FieldValue.serverTimestamp(),
                'user_id': user.uid,
              });
          result['write_permission'] = 'SUCCESS';
        } catch (e) {
          result['write_permission_error'] = e.toString();
        }

        // Test 5: Blood requests collection access
        try {
          final snapshot = await _firestore
              .collection(bloodRequestsCollection)
              .where('hospitalId', isEqualTo: user.uid)
              .limit(1)
              .get();
          result['blood_requests_read'] = 'SUCCESS';
          result['blood_requests_count'] = snapshot.docs.length;
        } catch (e) {
          result['blood_requests_read_error'] = e.toString();
        }

        // Test 6: Blood inventory collection access
        try {
          final snapshot = await _firestore
              .collection(bloodInventoryCollection)
              .where('hospitalId', isEqualTo: user.uid)
              .limit(1)
              .get();
          result['blood_inventory_read'] = 'SUCCESS';
          result['blood_inventory_count'] = snapshot.docs.length;
        } catch (e) {
          result['blood_inventory_read_error'] = e.toString();
        }
      }
    } catch (e) {
      result['connection_error'] = e.toString();
    }

    return result;
  }

  // Collections
  static const String usersCollection = 'users';
  static const String donorProfilesCollection = 'donor_profiles';
  static const String hospitalProfilesCollection = 'hospital_profiles';
  static const String adminProfilesCollection = 'admin_profiles';
  static const String bloodRequestsCollection = 'blood_requests';
  static const String donationRecordsCollection = 'donation_records';
  static const String bloodInventoryCollection = 'blood_inventory';
  static const String campaignsCollection = 'campaigns';

  // User Profile Operations

  // Create donor profile
  Future<void> createDonorProfile(DonorProfile profile) async {
    try {
      await _firestore
          .collection(donorProfilesCollection)
          .doc(profile.uid)
          .set(profile.toFirestore());
    } catch (e) {
      print('Error creating donor profile: $e');
      rethrow;
    }
  }

  // Create hospital profile
  Future<void> createHospitalProfile(HospitalProfile profile) async {
    try {
      await _firestore
          .collection(hospitalProfilesCollection)
          .doc(profile.uid)
          .set(profile.toFirestore());
    } catch (e) {
      print('Error creating hospital profile: $e');
      rethrow;
    }
  }

  // Create admin profile
  Future<void> createAdminProfile(AdminProfile profile) async {
    try {
      await _firestore
          .collection(adminProfilesCollection)
          .doc(profile.uid)
          .set(profile.toFirestore());
    } catch (e) {
      print('Error creating admin profile: $e');
      rethrow;
    }
  }

  // Get donor profile
  Future<DonorProfile?> getDonorProfile(String uid) async {
    try {
      final doc = await _firestore
          .collection(donorProfilesCollection)
          .doc(uid)
          .get();

      if (doc.exists) {
        return DonorProfile.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting donor profile: $e');
      return null;
    }
  }

  // Get hospital profile
  Future<HospitalProfile?> getHospitalProfile(String uid) async {
    try {
      final doc = await _firestore
          .collection(hospitalProfilesCollection)
          .doc(uid)
          .get();

      if (doc.exists) {
        return HospitalProfile.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting hospital profile: $e');
      return null;
    }
  }

  // Get admin profile
  Future<AdminProfile?> getAdminProfile(String uid) async {
    try {
      final doc = await _firestore
          .collection(adminProfilesCollection)
          .doc(uid)
          .get();

      if (doc.exists) {
        return AdminProfile.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting admin profile: $e');
      return null;
    }
  }

  // Update donor profile
  Future<void> updateDonorProfile(
    String uid,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _firestore
          .collection(donorProfilesCollection)
          .doc(uid)
          .update(updates);
    } catch (e) {
      print('Error updating donor profile: $e');
      rethrow;
    }
  }

  // Blood Request Operations

  // Create blood request
  Future<String> createBloodRequest(BloodRequest request) async {
    try {
      final docRef = await _firestore
          .collection(bloodRequestsCollection)
          .add(request.toFirestore());
      return docRef.id;
    } catch (e) {
      print('Error creating blood request: $e');
      rethrow;
    }
  }

  // Get all active blood requests
  Stream<List<BloodRequest>> getActiveBloodRequests() {
    return _firestore
        .collection(bloodRequestsCollection)
        .where('status', isEqualTo: 'active')
        .orderBy('urgencyLevel', descending: true)
        .orderBy('requestedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BloodRequest.fromFirestore(doc))
              .toList(),
        );
  }

  // Get blood requests by hospital
  Stream<List<BloodRequest>> getBloodRequestsByHospital(String hospitalUid) {
    return _firestore
        .collection(bloodRequestsCollection)
        .where('hospitalUid', isEqualTo: hospitalUid)
        .orderBy('requestedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BloodRequest.fromFirestore(doc))
              .toList(),
        );
  }

  // Get blood requests sent by a donor (peer-to-peer requests)
  Stream<List<BloodRequest>> getSentBloodRequests(String donorUid) {
    return _firestore
        .collection(bloodRequestsCollection)
        .where('hospitalUid', isEqualTo: donorUid) // hospitalUid stores the requester UID
        .snapshots()
        .map(
          (snapshot) {
            final requests = snapshot.docs
                .map((doc) => BloodRequest.fromFirestore(doc))
                .toList();
            
            // Sort by requestedAt in descending order (most recent first)
            requests.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
            
            return requests;
          },
        );
  }

  // Get blood requests received by a donor (where donor is the target in notes)
  Stream<List<BloodRequest>> getReceivedBloodRequests(String donorUid) {
    return _firestore
        .collection(bloodRequestsCollection)
        .where('targetDonorUid', isEqualTo: donorUid)
        .snapshots()
        .map(
          (snapshot) {
            final requests = snapshot.docs
                .map((doc) => BloodRequest.fromFirestore(doc))
                .toList();
            
            // Sort by requestedAt in descending order (most recent first)
            requests.sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
            
            return requests;
          },
        );
  }

  // Update blood request response (accept/decline)
  Future<void> updateBloodRequestResponse({
    required String requestId,
    required String responseStatus,
    String? responseMessage,
  }) async {
    try {
      await _firestore
          .collection(bloodRequestsCollection)
          .doc(requestId)
          .update({
            'responseStatus': responseStatus,
            'responseMessage': responseMessage,
            'respondedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      print('Error updating blood request response: $e');
      rethrow;
    }
  }

  // Get blood requests by blood type and location
  Stream<List<BloodRequest>> getBloodRequestsByTypeAndLocation({
    required BloodType bloodType,
    required UserGeoPoint userLocation,
    double radiusKm = 50.0,
  }) {
    // Note: For production, you'd want to use GeoFlutterFire or similar for proper geo queries
    return _firestore
        .collection(bloodRequestsCollection)
        .where('status', isEqualTo: 'active')
        .where('bloodType', isEqualTo: bloodType.toString().split('.').last)
        .orderBy('urgencyLevel', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BloodRequest.fromFirestore(doc))
              .where((request) {
                // Simple distance calculation (for demo purposes)
                final distance = _calculateDistance(
                  userLocation.latitude,
                  userLocation.longitude,
                  request.location.latitude,
                  request.location.longitude,
                );
                return distance <= radiusKm;
              })
              .toList(),
        );
  }

  // Accept blood request
  Future<void> acceptBloodRequest(String requestId, String donorUid) async {
    try {
      await _firestore
          .collection(bloodRequestsCollection)
          .doc(requestId)
          .update({
            'acceptedDonorUids': FieldValue.arrayUnion([donorUid]),
          });
    } catch (e) {
      print('Error accepting blood request: $e');
      rethrow;
    }
  }

  // Update blood request status
  Future<void> updateBloodRequestStatus(
    String requestId,
    BloodRequestStatus status,
  ) async {
    try {
      await _firestore
          .collection(bloodRequestsCollection)
          .doc(requestId)
          .update({'status': status.toString().split('.').last});
    } catch (e) {
      print('Error updating blood request status: $e');
      rethrow;
    }
  }

  // Donation Record Operations

  // Create donation record
  Future<String> createDonationRecord(DonationRecord record) async {
    try {
      final docRef = await _firestore
          .collection(donationRecordsCollection)
          .add(record.toFirestore());

      // Update donor's last donation date
      if (record.status == DonationStatus.completed) {
        await updateDonorProfile(record.donorUid, {
          'lastDonation': Timestamp.fromDate(record.donatedAt),
        });
      }

      return docRef.id;
    } catch (e) {
      print('Error creating donation record: $e');
      rethrow;
    }
  }

  // Get donation records by donor
  Stream<List<DonationRecord>> getDonationsByDonor(String donorUid) {
    return _firestore
        .collection(donationRecordsCollection)
        .where('donorUid', isEqualTo: donorUid)
        .orderBy('donatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => DonationRecord.fromFirestore(doc))
              .toList(),
        );
  }

  // Get donation records by hospital
  Stream<List<DonationRecord>> getDonationsByHospital(String hospitalUid) {
    return _firestore
        .collection(donationRecordsCollection)
        .where('hospitalUid', isEqualTo: hospitalUid)
        .orderBy('donatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => DonationRecord.fromFirestore(doc))
              .toList(),
        );
  }

  // Campaign Operations

  // Create campaign
  Future<String> createCampaign(BloodCampaign campaign) async {
    try {
      final docRef = await _firestore
          .collection(campaignsCollection)
          .add(campaign.toFirestore());
      return docRef.id;
    } catch (e) {
      print('Error creating campaign: $e');
      rethrow;
    }
  }

  // Get all campaigns
  Stream<List<BloodCampaign>> getAllCampaigns() {
    return _firestore
        .collection(campaignsCollection)
        .orderBy('startDate', descending: false)
        .snapshots()
        .handleError((error) {
          print('Error fetching campaigns: $error');
          // Return empty list on error
          return <BloodCampaign>[];
        })
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BloodCampaign.fromFirestore(doc))
              .toList(),
        );
  }

  // Get active campaigns
  Stream<List<BloodCampaign>> getActiveCampaigns() {
    final now = DateTime.now();
    return _firestore
        .collection(campaignsCollection)
        .where('status', isEqualTo: 'active')
        .where('endDate', isGreaterThan: Timestamp.fromDate(now))
        .orderBy('endDate')
        .orderBy('startDate')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BloodCampaign.fromFirestore(doc))
              .toList(),
        );
  }

  // Register for campaign
  Future<void> registerForCampaign(String campaignId, String donorUid) async {
    try {
      await _firestore.collection(campaignsCollection).doc(campaignId).update({
        'registeredDonorUids': FieldValue.arrayUnion([donorUid]),
        'registeredDonors': FieldValue.increment(1),
      });
    } catch (e) {
      print('Error registering for campaign: $e');
      rethrow;
    }
  }

  // Search Operations

  // Search donors by blood type and location
  Future<List<DonorProfile>> searchDonorsByBloodType({
    required BloodType bloodType,
    required UserGeoPoint location,
    double radiusKm = 50.0,
    bool availableOnly = true,
  }) async {
    try {
      Query query = _firestore
          .collection(donorProfilesCollection)
          .where('bloodType', isEqualTo: bloodType.toString().split('.').last);

      if (availableOnly) {
        query = query.where('isAvailable', isEqualTo: true);
      }

      final snapshot = await query.get();
      final donors = snapshot.docs
          .map((doc) => DonorProfile.fromFirestore(doc))
          .where((donor) {
            final distance = _calculateDistance(
              location.latitude,
              location.longitude,
              donor.location.latitude,
              donor.location.longitude,
            );
            return distance <= radiusKm;
          })
          .toList();

      // Sort by distance
      donors.sort((a, b) {
        final distanceA = _calculateDistance(
          location.latitude,
          location.longitude,
          a.location.latitude,
          a.location.longitude,
        );
        final distanceB = _calculateDistance(
          location.latitude,
          location.longitude,
          b.location.latitude,
          b.location.longitude,
        );
        return distanceA.compareTo(distanceB);
      });

      return donors;
    } catch (e) {
      print('Error searching donors: $e');
      return [];
    }
  }

  // Statistics Operations

  // Get donation statistics for admin dashboard
  Future<Map<String, dynamic>> getDonationStatistics() async {
    try {
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      // Total donations this month
      final monthlyDonations = await _firestore
          .collection(donationRecordsCollection)
          .where('donatedAt', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .where('status', isEqualTo: 'completed')
          .get();

      // Total active requests
      final activeRequests = await _firestore
          .collection(bloodRequestsCollection)
          .where('status', isEqualTo: 'active')
          .get();

      // Total registered donors
      final totalDonors = await _firestore
          .collection(donorProfilesCollection)
          .get();

      // Total hospitals
      final totalHospitals = await _firestore
          .collection(hospitalProfilesCollection)
          .get();

      return {
        'monthlyDonations': monthlyDonations.size,
        'activeRequests': activeRequests.size,
        'totalDonors': totalDonors.size,
        'totalHospitals': totalHospitals.size,
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error getting donation statistics: $e');
      return {};
    }
  }

  // Utility Methods

  // Simple distance calculation using Haversine formula
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadiusKm = 6371.0;

    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);

    final double a =
        Math.sin(dLat / 2) * Math.sin(dLat / 2) +
        Math.cos(_degreesToRadians(lat1)) *
            Math.cos(_degreesToRadians(lat2)) *
            Math.sin(dLon / 2) *
            Math.sin(dLon / 2);

    final double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

    return earthRadiusKm * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (Math.pi / 180);
  }

  // Cleanup expired requests (should be called periodically)
  Future<void> cleanupExpiredRequests() async {
    try {
      final now = DateTime.now();
      final expiredRequests = await _firestore
          .collection(bloodRequestsCollection)
          .where('status', isEqualTo: 'active')
          .where('requiredBy', isLessThan: Timestamp.fromDate(now))
          .get();

      final batch = _firestore.batch();
      for (final doc in expiredRequests.docs) {
        batch.update(doc.reference, {'status': 'expired'});
      }

      await batch.commit();
      print('Cleaned up ${expiredRequests.size} expired requests');
    } catch (e) {
      print('Error cleaning up expired requests: $e');
    }
  }

  // ========== HOSPITAL BLOOD REQUEST MANAGEMENT ==========

  // Create hospital blood request
  Future<String> createHospitalBloodRequest(
    Map<String, dynamic> requestData,
  ) async {
    try {
      print(
        'DEBUG: DatabaseService - Creating blood request with data: $requestData',
      );

      final finalData = {
        ...requestData,
        'requestedAt': Timestamp.fromDate(DateTime.now()),
        'status': 'active',
        'matchedDonorIds': [],
        'acceptedDonorIds': [],
      };

      print('DEBUG: DatabaseService - Final data to save: $finalData');
      print('DEBUG: DatabaseService - Collection: $bloodRequestsCollection');

      final docRef = await _firestore
          .collection(bloodRequestsCollection)
          .add(finalData);

      print('DEBUG: DatabaseService - Request created with ID: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      print(
        'ERROR: DatabaseService - Error creating hospital blood request: $e',
      );
      rethrow;
    }
  }

  // Get hospital blood requests stream
  Stream<List<Map<String, dynamic>>> getHospitalBloodRequests(
    String hospitalId,
  ) {
    print(
      'DEBUG: DatabaseService - Getting blood requests for hospital: $hospitalId',
    );
    print('DEBUG: DatabaseService - Collection: $bloodRequestsCollection');

    return _firestore
        .collection(bloodRequestsCollection)
        .where('hospitalId', isEqualTo: hospitalId)
        .snapshots()
        .handleError((error) {
          print('ERROR: DatabaseService - Stream error: $error');
        })
        .map((snapshot) {
          print(
            'DEBUG: DatabaseService - Received snapshot with ${snapshot.docs.length} documents',
          );
          final result = snapshot.docs.map((doc) {
            print(
              'DEBUG: DatabaseService - Document ID: ${doc.id}, Data: ${doc.data()}',
            );
            return {'id': doc.id, ...doc.data()};
          }).toList();

          // Sort by requestedAt in client instead of server to avoid index requirement
          result.sort((a, b) {
            final aTime = a['requestedAt'] as Timestamp?;
            final bTime = b['requestedAt'] as Timestamp?;
            if (aTime == null && bTime == null) return 0;
            if (aTime == null) return 1;
            if (bTime == null) return -1;
            return bTime.compareTo(aTime); // Descending order (newest first)
          });

          print(
            'DEBUG: DatabaseService - Returning ${result.length} requests (sorted)',
          );
          return result;
        });
  }

  // Update blood request
  Future<void> updateBloodRequest(
    String requestId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _firestore
          .collection(bloodRequestsCollection)
          .doc(requestId)
          .update({
            ...updates,
            'updatedAt': Timestamp.fromDate(DateTime.now()),
          });
    } catch (e) {
      print('Error updating blood request: $e');
      rethrow;
    }
  }

  // Delete blood request
  Future<void> deleteBloodRequest(String requestId) async {
    try {
      await _firestore
          .collection(bloodRequestsCollection)
          .doc(requestId)
          .delete();
    } catch (e) {
      print('Error deleting blood request: $e');
      rethrow;
    }
  }

  // Get blood requests by status
  Stream<List<Map<String, dynamic>>> getBloodRequestsByStatus(
    String hospitalId,
    String status,
  ) {
    return _firestore
        .collection(bloodRequestsCollection)
        .where('hospitalId', isEqualTo: hospitalId)
        .where('status', isEqualTo: status)
        .snapshots()
        .map((snapshot) {
          final result = snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList();

          // Sort by requestedAt in client instead of server to avoid index requirement
          result.sort((a, b) {
            final aTime = a['requestedAt'] as Timestamp?;
            final bTime = b['requestedAt'] as Timestamp?;
            if (aTime == null && bTime == null) return 0;
            if (aTime == null) return 1;
            if (bTime == null) return -1;
            return bTime.compareTo(aTime); // Descending order (newest first)
          });

          return result;
        });
  }

  // ========== HOSPITAL INVENTORY MANAGEMENT ==========

  // Add blood inventory item
  Future<String> addBloodInventoryItem(
    Map<String, dynamic> inventoryData,
  ) async {
    try {
      print(
        'DEBUG: DatabaseService - Creating inventory item with data: $inventoryData',
      );

      final finalData = {
        ...inventoryData,
        'createdAt': Timestamp.fromDate(DateTime.now()),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
        'status': 'available',
      };

      print(
        'DEBUG: DatabaseService - Final inventory data to save: $finalData',
      );
      print('DEBUG: DatabaseService - Collection: $bloodInventoryCollection');

      final docRef = await _firestore
          .collection(bloodInventoryCollection)
          .add(finalData);

      print(
        'DEBUG: DatabaseService - Inventory item created with ID: ${docRef.id}',
      );
      return docRef.id;
    } catch (e) {
      print('ERROR: DatabaseService - Error adding blood inventory item: $e');
      rethrow;
    }
  }

  // Get hospital inventory stream
  Stream<List<Map<String, dynamic>>> getHospitalInventory(String hospitalId) {
    print(
      'DEBUG: DatabaseService - Getting inventory for hospital: $hospitalId',
    );
    print('DEBUG: DatabaseService - Collection: $bloodInventoryCollection');

    return _firestore
        .collection(bloodInventoryCollection)
        .where('hospitalId', isEqualTo: hospitalId)
        .snapshots()
        .handleError((error) {
          print('ERROR: DatabaseService - Inventory stream error: $error');
        })
        .map((snapshot) {
          print(
            'DEBUG: DatabaseService - Received inventory snapshot with ${snapshot.docs.length} documents',
          );
          final result = snapshot.docs.map((doc) {
            print(
              'DEBUG: DatabaseService - Inventory Document ID: ${doc.id}, Data: ${doc.data()}',
            );
            return {'id': doc.id, ...doc.data()};
          }).toList();

          // Sort by expiration date in client instead of server to avoid index requirement
          result.sort((a, b) {
            final aDate = a['expirationDate'] as Timestamp?;
            final bDate = b['expirationDate'] as Timestamp?;
            if (aDate == null && bDate == null) return 0;
            if (aDate == null) return 1;
            if (bDate == null) return -1;
            return aDate.compareTo(bDate); // Ascending order (earliest first)
          });

          print(
            'DEBUG: DatabaseService - Returning ${result.length} inventory items (sorted)',
          );
          return result;
        });
  }

  // Update inventory item
  Future<void> updateInventoryItem(
    String itemId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await _firestore.collection(bloodInventoryCollection).doc(itemId).update({
        ...updates,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      print('Error updating inventory item: $e');
      rethrow;
    }
  }

  // Delete inventory item
  Future<void> deleteInventoryItem(String itemId) async {
    try {
      await _firestore
          .collection(bloodInventoryCollection)
          .doc(itemId)
          .delete();
    } catch (e) {
      print('Error deleting inventory item: $e');
      rethrow;
    }
  }

  // Get inventory by blood type
  Stream<List<Map<String, dynamic>>> getInventoryByBloodType(
    String hospitalId,
    String bloodType,
  ) {
    return _firestore
        .collection(bloodInventoryCollection)
        .where('hospitalId', isEqualTo: hospitalId)
        .where('bloodType', isEqualTo: bloodType)
        .where('status', isEqualTo: 'available')
        .orderBy('expirationDate', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Get expiring inventory (within 7 days)
  Stream<List<Map<String, dynamic>>> getExpiringInventory(String hospitalId) {
    print(
      'DEBUG: DatabaseService - Getting expiring inventory for hospital: $hospitalId',
    );

    return _firestore
        .collection(bloodInventoryCollection)
        .where('hospitalId', isEqualTo: hospitalId)
        .snapshots()
        .handleError((error) {
          print(
            'ERROR: DatabaseService - Expiring inventory stream error: $error',
          );
        })
        .map((snapshot) {
          print(
            'DEBUG: DatabaseService - Received expiring inventory snapshot with ${snapshot.docs.length} documents',
          );

          final sevenDaysFromNow = DateTime.now().add(const Duration(days: 7));

          final result = snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .where((item) {
                // Filter in client: available status and expiring within 7 days
                final status = item['status'] as String? ?? 'available';
                final expirationDate = (item['expirationDate'] as Timestamp?)
                    ?.toDate();

                return status == 'available' &&
                    expirationDate != null &&
                    expirationDate.isBefore(sevenDaysFromNow);
              })
              .toList();

          // Sort by expiration date in client (earliest first)
          result.sort((a, b) {
            final aDate = (a['expirationDate'] as Timestamp?)?.toDate();
            final bDate = (b['expirationDate'] as Timestamp?)?.toDate();
            if (aDate == null && bDate == null) return 0;
            if (aDate == null) return 1;
            if (bDate == null) return -1;
            return aDate.compareTo(bDate);
          });

          print(
            'DEBUG: DatabaseService - Returning ${result.length} expiring inventory items',
          );
          return result;
        });
  }

  // Get inventory summary for dashboard
  Future<Map<String, int>> getInventorySummary(String hospitalId) async {
    try {
      final inventory = await _firestore
          .collection(bloodInventoryCollection)
          .where('hospitalId', isEqualTo: hospitalId)
          .where('status', isEqualTo: 'available')
          .get();

      final summary = <String, int>{};
      final bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

      // Initialize all blood types with 0
      for (final type in bloodTypes) {
        summary[type] = 0;
      }

      // Count available units by blood type
      for (final doc in inventory.docs) {
        final data = doc.data();
        final bloodType = data['bloodType'] as String? ?? '';
        final quantity = data['quantity'] as int? ?? 0;

        if (bloodTypes.contains(bloodType)) {
          summary[bloodType] = (summary[bloodType] ?? 0) + quantity;
        }
      }

      return summary;
    } catch (e) {
      print('Error getting inventory summary: $e');
      return {};
    }
  }

  // ========== ADMIN OPERATIONS ==========

  // Get all donors
  Stream<List<Map<String, dynamic>>> getAllDonors() {
    return _firestore.collection(donorProfilesCollection).snapshots().asyncMap((
      snapshot,
    ) async {
      final donors = <Map<String, dynamic>>[];
      for (final doc in snapshot.docs) {
        final donorData = {'id': doc.id, ...doc.data()};
        // Fetch user data to get the name and email
        try {
          final userDoc = await _firestore
              .collection(usersCollection)
              .doc(doc.id)
              .get();
          if (userDoc.exists) {
            final userData = userDoc.data() as Map<String, dynamic>;
            donorData['name'] = userData['name'];
            donorData['email'] = userData['email'];
            donorData['isVerified'] = userData['isVerified'] ?? false;
          }
        } catch (e) {
          // If user fetch fails, continue without name
          donorData['name'] = 'Unknown';
          donorData['email'] = 'N/A';
        }
        donors.add(donorData);
      }
      return donors;
    });
  }

  // Get all hospitals
  Stream<List<Map<String, dynamic>>> getAllHospitals() {
    return _firestore
        .collection(hospitalProfilesCollection)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Get all blood requests (for admin)
  Stream<List<Map<String, dynamic>>> getAllBloodRequests() {
    return _firestore.collection(bloodRequestsCollection).snapshots().map((
      snapshot,
    ) {
      final result = snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();

      // Sort by requestedAt in client
      result.sort((a, b) {
        final aTime = a['requestedAt'] as Timestamp?;
        final bTime = b['requestedAt'] as Timestamp?;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime); // Descending order (newest first)
      });

      return result;
    });
  }

  // Get all campaigns (for admin)
  Stream<List<Map<String, dynamic>>> getAllCampaignsForAdmin() {
    return _firestore
        .collection(campaignsCollection)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Get admin dashboard statistics (Stream for real-time updates)
  Stream<Map<String, dynamic>> getAdminDashboardStatsStream() {
    return _firestore
        .collection(donorProfilesCollection)
        .snapshots()
        .asyncMap((donorsSnapshot) async {
      try {
        final now = DateTime.now();
        final thirtyDaysAgo = now.subtract(const Duration(days: 30));

        // Total hospitals
        final hospitalsSnapshot = await _firestore
            .collection(hospitalProfilesCollection)
            .get();

        // Total active blood requests
        final activeRequestsSnapshot = await _firestore
            .collection(bloodRequestsCollection)
            .where('status', isEqualTo: 'active')
            .get();

        // Total donations this month
        final monthlyDonationsSnapshot = await _firestore
            .collection(donationRecordsCollection)
            .where('donatedAt', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
            .where('status', isEqualTo: 'completed')
            .get();

        // Total active campaigns
        final activeCampaignsSnapshot = await _firestore
            .collection(campaignsCollection)
            .where('status', isEqualTo: 'active')
            .get();

        // Blood inventory summary (count donors by blood type)
        final bloodInventory = <String, int>{};
        final bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

        // Initialize all blood types with 0
        for (final type in bloodTypes) {
          bloodInventory[type] = 0;
        }

        // Count donors by blood type
        for (final doc in donorsSnapshot.docs) {
          final data = doc.data();
          final bloodType = data['bloodType'] as String? ?? '';

          if (bloodTypes.contains(bloodType)) {
            bloodInventory[bloodType] = (bloodInventory[bloodType] ?? 0) + 1;
          }
        }

        return {
          'totalDonors': donorsSnapshot.size,
          'totalHospitals': hospitalsSnapshot.size,
          'activeRequests': activeRequestsSnapshot.size,
          'monthlyDonations': monthlyDonationsSnapshot.size,
          'activeCampaigns': activeCampaignsSnapshot.size,
          'bloodInventory': bloodInventory,
          'lastUpdated': DateTime.now().toIso8601String(),
        };
      } catch (e) {
        print('Error getting admin dashboard stats: $e');
        return {};
      }
    });
  }

  // Get admin dashboard statistics (Future - kept for backward compatibility)
  Future<Map<String, dynamic>> getAdminDashboardStats() async {
    try {
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));

      // Total donors
      final donorsSnapshot = await _firestore
          .collection(donorProfilesCollection)
          .get();

      // Total hospitals
      final hospitalsSnapshot = await _firestore
          .collection(hospitalProfilesCollection)
          .get();

      // Total active blood requests
      final activeRequestsSnapshot = await _firestore
          .collection(bloodRequestsCollection)
          .where('status', isEqualTo: 'active')
          .get();

      // Total donations this month
      final monthlyDonationsSnapshot = await _firestore
          .collection(donationRecordsCollection)
          .where('donatedAt', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .where('status', isEqualTo: 'completed')
          .get();

      // Total active campaigns
      final activeCampaignsSnapshot = await _firestore
          .collection(campaignsCollection)
          .where('status', isEqualTo: 'active')
          .get();

      // Blood inventory summary (count donors by blood type from already fetched donorsSnapshot)
      final bloodInventory = <String, int>{};
      final bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

      // Initialize all blood types with 0
      for (final type in bloodTypes) {
        bloodInventory[type] = 0;
      }

      // Count donors by blood type
      for (final doc in donorsSnapshot.docs) {
        final data = doc.data();
        final bloodType = data['bloodType'] as String? ?? '';

        if (bloodTypes.contains(bloodType)) {
          bloodInventory[bloodType] = (bloodInventory[bloodType] ?? 0) + 1;
        }
      }

      return {
        'totalDonors': donorsSnapshot.size,
        'totalHospitals': hospitalsSnapshot.size,
        'activeRequests': activeRequestsSnapshot.size,
        'monthlyDonations': monthlyDonationsSnapshot.size,
        'activeCampaigns': activeCampaignsSnapshot.size,
        'bloodInventory': bloodInventory,
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error getting admin dashboard stats: $e');
      return {};
    }
  }

  // Get recent activities (for admin dashboard)
  Stream<List<Map<String, dynamic>>> getRecentActivities({int limit = 10}) {
    return _firestore
        .collection(donationRecordsCollection)
        .orderBy('donatedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList(),
        );
  }

  // Update user verification status (admin only)
  Future<void> updateUserVerification(
    String userId,
    String userType,
    bool isVerified,
  ) async {
    try {
      String collection;
      switch (userType.toLowerCase()) {
        case 'donor':
          collection = donorProfilesCollection;
          break;
        case 'hospital':
          collection = hospitalProfilesCollection;
          break;
        default:
          throw Exception('Invalid user type: $userType');
      }

      // Update both profile collection and users collection
      final batch = _firestore.batch();
      
      batch.update(
        _firestore.collection(collection).doc(userId),
        {
          'isVerified': isVerified,
          'verifiedAt': isVerified ? Timestamp.fromDate(DateTime.now()) : null,
        },
      );
      
      batch.update(
        _firestore.collection(usersCollection).doc(userId),
        {
          'isVerified': isVerified,
          'verifiedAt': isVerified ? Timestamp.fromDate(DateTime.now()) : null,
        },
      );
      
      await batch.commit();
    } catch (e) {
      print('Error updating user verification: $e');
      rethrow;
    }
  }

  // Get donation statistics for a specific donor
  Future<Map<String, dynamic>> getDonorStatistics(String donorUid) async {
    try {
      final donations = await _firestore
          .collection(donationRecordsCollection)
          .where('donorUid', isEqualTo: donorUid)
          .where('status', isEqualTo: 'completed')
          .get();

      final donorProfile = await getDonorProfile(donorUid);

      return {
        'totalDonations': donations.size,
        'lastDonation': donorProfile?.lastDonation?.toIso8601String(),
        'bloodType': donorProfile?.bloodType.toString().split('.').last,
      };
    } catch (e) {
      print('Error getting donor statistics: $e');
      return {};
    }
  }

  // Get blood request statistics for a specific hospital
  Future<Map<String, dynamic>> getHospitalStatistics(String hospitalUid) async {
    try {
      final allRequests = await _firestore
          .collection(bloodRequestsCollection)
          .where('hospitalUid', isEqualTo: hospitalUid)
          .get();

      final fulfilledRequests = await _firestore
          .collection(bloodRequestsCollection)
          .where('hospitalUid', isEqualTo: hospitalUid)
          .where('status', isEqualTo: 'fulfilled')
          .get();

      final donations = await _firestore
          .collection(donationRecordsCollection)
          .where('hospitalUid', isEqualTo: hospitalUid)
          .where('status', isEqualTo: 'completed')
          .get();

      return {
        'totalRequests': allRequests.size,
        'fulfilledRequests': fulfilledRequests.size,
        'totalDonations': donations.size,
      };
    } catch (e) {
      print('Error getting hospital statistics: $e');
      return {};
    }
  }

  // Delete donor (admin only)
  Future<void> deleteDonor(String donorId) async {
    try {
      // Delete donor profile
      await _firestore.collection(donorProfilesCollection).doc(donorId).delete();
      
      // Delete user account
      await _firestore.collection(usersCollection).doc(donorId).delete();
      
      print('Donor deleted successfully: $donorId');
    } catch (e) {
      print('Error deleting donor: $e');
      rethrow;
    }
  }

  // Delete hospital (admin only)
  Future<void> deleteHospital(String hospitalId) async {
    try {
      // Delete hospital profile
      await _firestore.collection(hospitalProfilesCollection).doc(hospitalId).delete();
      
      // Delete user account
      await _firestore.collection(usersCollection).doc(hospitalId).delete();
      
      print('Hospital deleted successfully: $hospitalId');
    } catch (e) {
      print('Error deleting hospital: $e');
      rethrow;
    }
  }
}

// Mathematical functions are imported at the top
