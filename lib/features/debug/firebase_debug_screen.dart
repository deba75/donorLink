import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/database_service.dart';

class FirebaseDebugScreen extends StatefulWidget {
  const FirebaseDebugScreen({Key? key}) : super(key: key);

  @override
  State<FirebaseDebugScreen> createState() => _FirebaseDebugScreenState();
}

class _FirebaseDebugScreenState extends State<FirebaseDebugScreen> {
  final DatabaseService _databaseService = DatabaseService();
  String _debugOutput = '';
  bool _isLoading = false;

  void _addDebugLine(String line) {
    setState(() {
      _debugOutput += '${DateTime.now().toIso8601String()}: $line\n';
    });
    print('FIREBASE_DEBUG: $line');
  }

  void _clearDebug() {
    setState(() {
      _debugOutput = '';
    });
  }

  Future<void> _testFirebaseConnection() async {
    setState(() {
      _isLoading = true;
    });
    
    _addDebugLine('=== Testing Firebase Connection ===');
    
    try {
      final testResults = await _databaseService.testFirebaseConnection();
      
      for (final entry in testResults.entries) {
        _addDebugLine('${entry.key}: ${entry.value}');
      }
      
    } catch (e) {
      _addDebugLine('ERROR: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _testCreateBloodRequest() async {
    setState(() {
      _isLoading = true;
    });
    
    _addDebugLine('=== Testing Blood Request Creation ===');
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _addDebugLine('ERROR: No user logged in');
        return;
      }
      
      final requestData = {
        'hospitalId': user.uid,
        'hospitalName': 'Debug Test Hospital',
        'title': 'Debug Test Request',
        'description': 'This is a test request created from debug screen',
        'bloodType': 'A+',
        'unitsNeeded': 2,
        'urgencyLevel': 'medium',
        'contactPhone': '+1234567890',
        'contactEmail': 'debug@test.com',
      };
      
      _addDebugLine('Creating request with data: $requestData');
      
      final requestId = await _databaseService.createHospitalBloodRequest(requestData);
      _addDebugLine('✓ Request created successfully with ID: $requestId');
      
      // Try to read the request back
      _addDebugLine('Reading request back...');
      final doc = await FirebaseFirestore.instance
          .collection('blood_requests')
          .doc(requestId)
          .get();
      
      if (doc.exists) {
        _addDebugLine('✓ Request exists in Firestore');
        _addDebugLine('Request data: ${doc.data()}');
      } else {
        _addDebugLine('ERROR: Request not found in Firestore');
      }
      
    } catch (e) {
      _addDebugLine('ERROR: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _testReadBloodRequests() async {
    setState(() {
      _isLoading = true;
    });
    
    _addDebugLine('=== Testing Blood Request Reading ===');
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _addDebugLine('ERROR: No user logged in');
        return;
      }
      
      _addDebugLine('Querying blood requests for hospital: ${user.uid}');
      
      // Direct Firestore query
      final snapshot = await FirebaseFirestore.instance
          .collection('blood_requests')
          .where('hospitalId', isEqualTo: user.uid)
          .get();
      
      _addDebugLine('Direct query returned ${snapshot.docs.length} documents');
      
      for (final doc in snapshot.docs) {
        _addDebugLine('Document ID: ${doc.id}');
        _addDebugLine('Document data: ${doc.data()}');
      }
      
      // Test the stream
      _addDebugLine('Testing stream...');
      final streamData = await _databaseService
          .getHospitalBloodRequests(user.uid)
          .first;
      
      _addDebugLine('Stream returned ${streamData.length} requests');
      
    } catch (e) {
      _addDebugLine('ERROR: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _testCreateInventoryItem() async {
    setState(() {
      _isLoading = true;
    });
    
    _addDebugLine('=== Testing Inventory Item Creation ===');
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _addDebugLine('ERROR: No user logged in');
        return;
      }
      
      final inventoryData = {
        'hospitalId': user.uid,
        'bloodType': 'O+',
        'batchNumber': 'DEBUG${DateTime.now().millisecondsSinceEpoch}',
        'quantity': 1,
        'collectionDate': DateTime.now(),
        'expirationDate': DateTime.now().add(const Duration(days: 42)),
        'donorName': 'Debug Test Donor',
        'storageLocation': 'Debug Storage',
        'createdBy': user.uid,
      };
      
      _addDebugLine('Creating inventory item with data: $inventoryData');
      
      final itemId = await _databaseService.addBloodInventoryItem(inventoryData);
      _addDebugLine('✓ Inventory item created successfully with ID: $itemId');
      
      // Try to read the item back
      _addDebugLine('Reading inventory item back...');
      final doc = await FirebaseFirestore.instance
          .collection('blood_inventory')
          .doc(itemId)
          .get();
      
      if (doc.exists) {
        _addDebugLine('✓ Inventory item exists in Firestore');
        _addDebugLine('Inventory data: ${doc.data()}');
      } else {
        _addDebugLine('ERROR: Inventory item not found in Firestore');
      }
      
    } catch (e) {
      _addDebugLine('ERROR: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _testReadInventory() async {
    setState(() {
      _isLoading = true;
    });
    
    _addDebugLine('=== Testing Inventory Reading ===');
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _addDebugLine('ERROR: No user logged in');
        return;
      }
      
      _addDebugLine('Querying inventory for hospital: ${user.uid}');
      
      // Direct Firestore query
      final snapshot = await FirebaseFirestore.instance
          .collection('blood_inventory')
          .where('hospitalId', isEqualTo: user.uid)
          .get();
      
      _addDebugLine('Direct query returned ${snapshot.docs.length} documents');
      
      for (final doc in snapshot.docs) {
        _addDebugLine('Document ID: ${doc.id}');
        _addDebugLine('Document data: ${doc.data()}');
      }
      
      // Test the stream
      _addDebugLine('Testing inventory stream...');
      final streamData = await _databaseService
          .getHospitalInventory(user.uid)
          .first;
      
      _addDebugLine('Stream returned ${streamData.length} inventory items');
      
    } catch (e) {
      _addDebugLine('ERROR: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firebase Debug'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _testFirebaseConnection,
                    child: const Text('Test Connection'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _testCreateBloodRequest,
                    child: const Text('Create Request'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _testReadBloodRequests,
                    child: const Text('Read Requests'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _clearDebug,
                    child: const Text('Clear Debug'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _testCreateInventoryItem,
                    child: const Text('Create Inventory'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _testReadInventory,
                    child: const Text('Read Inventory'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _debugOutput.isEmpty ? 'Debug output will appear here...' : _debugOutput,
                    style: const TextStyle(
                      color: Colors.green,
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}