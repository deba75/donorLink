import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants.dart';
import '../../../core/database_service.dart';
import '../../../widgets/custom_button.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/blood_group_selector.dart';
import '../models/inventory.dart';

class HospitalInventoryManagementScreen extends ConsumerStatefulWidget {
  const HospitalInventoryManagementScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HospitalInventoryManagementScreen> createState() => 
      _HospitalInventoryManagementScreenState();
}

class _HospitalInventoryManagementScreenState 
    extends ConsumerState<HospitalInventoryManagementScreen> 
    with SingleTickerProviderStateMixin {
  
  late TabController _tabController;
  final DatabaseService _databaseService = DatabaseService();
  String? _hospitalId;
  String _selectedBloodTypeFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _hospitalId = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hospitalId == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please log in to access this feature'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Blood Inventory',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppConstants.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppConstants.primaryColor,
          isScrollable: true,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Available'),
            Tab(text: 'Expiring Soon'),
            Tab(text: 'Summary'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _showAddInventoryDialog(),
            icon: const Icon(Icons.add),
            tooltip: 'Add Blood Unit',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedBloodTypeFilter = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All Blood Types')),
              const PopupMenuItem(value: 'A+', child: Text('A+')),
              const PopupMenuItem(value: 'A-', child: Text('A-')),
              const PopupMenuItem(value: 'B+', child: Text('B+')),
              const PopupMenuItem(value: 'B-', child: Text('B-')),
              const PopupMenuItem(value: 'AB+', child: Text('AB+')),
              const PopupMenuItem(value: 'AB-', child: Text('AB-')),
              const PopupMenuItem(value: 'O+', child: Text('O+')),
              const PopupMenuItem(value: 'O-', child: Text('O-')),
            ],
            child: Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppConstants.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.filter_list, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    _selectedBloodTypeFilter == 'all' 
                        ? 'Filter' 
                        : _selectedBloodTypeFilter,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildInventoryList('all'),
          _buildInventoryList('available'),
          _buildExpiringInventoryList(),
          _buildInventorySummary(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddInventoryDialog(),
        backgroundColor: AppConstants.primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildInventoryList(String filter) {
    print('DEBUG: Building inventory list for filter: $filter, hospitalId: $_hospitalId');
    
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _databaseService.getHospitalInventory(_hospitalId!),
      builder: (context, snapshot) {
        print('DEBUG: Inventory StreamBuilder - ConnectionState: ${snapshot.connectionState}');
        print('DEBUG: Inventory StreamBuilder - HasError: ${snapshot.hasError}');
        if (snapshot.hasData) {
          print('DEBUG: Inventory StreamBuilder - Data length: ${snapshot.data?.length}');
        }
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          print('DEBUG: Inventory StreamBuilder Error: ${snapshot.error}');
          print('DEBUG: Inventory StreamBuilder StackTrace: ${snapshot.stackTrace}');
          
          String errorMessage = 'Error loading inventory';
          String errorDetails = '${snapshot.error}';
          
          // Check for specific Firestore errors
          if (errorDetails.contains('index')) {
            errorMessage = 'Database index error';
            errorDetails = 'The inventory query requires a database index. This has been fixed in the latest update.';
          } else if (errorDetails.contains('permission')) {
            errorMessage = 'Permission error';
            errorDetails = 'You don\'t have permission to access blood inventory. Please check your account role.';
          }
          
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    errorMessage,
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    errorDetails,
                    style: TextStyle(color: Colors.red[400], fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => setState(() {}),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        List<Map<String, dynamic>> inventory = snapshot.data ?? [];

        // Apply filters
        if (filter == 'available') {
          inventory = inventory.where((item) {
            final status = item['status'] as String? ?? 'available';
            final expirationDate = (item['expirationDate'] as Timestamp?)?.toDate();
            return status == 'available' && 
                   (expirationDate == null || expirationDate.isAfter(DateTime.now()));
          }).toList();
        }

        if (_selectedBloodTypeFilter != 'all') {
          inventory = inventory.where((item) => 
            item['bloodType'] == _selectedBloodTypeFilter).toList();
        }

        if (inventory.isEmpty) {
          return _buildEmptyState(filter);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: inventory.length,
          itemBuilder: (context, index) {
            return _buildInventoryCard(inventory[index]);
          },
        );
      },
    );
  }

  Widget _buildExpiringInventoryList() {
    print('DEBUG: Building expiring inventory list for hospitalId: $_hospitalId');
    
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _databaseService.getExpiringInventory(_hospitalId!),
      builder: (context, snapshot) {
        print('DEBUG: Expiring Inventory StreamBuilder - ConnectionState: ${snapshot.connectionState}');
        print('DEBUG: Expiring Inventory StreamBuilder - HasError: ${snapshot.hasError}');
        if (snapshot.hasData) {
          print('DEBUG: Expiring Inventory StreamBuilder - Data length: ${snapshot.data?.length}');
        }
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          print('DEBUG: Expiring Inventory StreamBuilder Error: ${snapshot.error}');
          print('DEBUG: Expiring Inventory StreamBuilder StackTrace: ${snapshot.stackTrace}');
          
          String errorMessage = 'Error loading expiring inventory';
          String errorDetails = '${snapshot.error}';
          
          // Check for specific Firestore errors
          if (errorDetails.contains('index')) {
            errorMessage = 'Database index error';
            errorDetails = 'The expiring inventory query requires a database index. This has been fixed in the latest update.';
          } else if (errorDetails.contains('permission')) {
            errorMessage = 'Permission error';
            errorDetails = 'You don\'t have permission to access expiring inventory. Please check your account role.';
          }
          
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    errorMessage,
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    errorDetails,
                    style: TextStyle(color: Colors.red[400], fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => setState(() {}),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final inventory = snapshot.data ?? [];

        if (inventory.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.schedule, size: 64, color: Colors.green),
                SizedBox(height: 16),
                Text(
                  'No Blood Units Expiring Soon',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.green,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'All blood units have sufficient shelf life',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.orange.shade600),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${inventory.length} blood unit(s) expiring within 7 days. Consider using them soon or notify donors.',
                      style: TextStyle(
                        color: Colors.orange.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: inventory.length,
                itemBuilder: (context, index) {
                  return _buildInventoryCard(inventory[index], showExpirationWarning: true);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInventorySummary() {
    return FutureBuilder<Map<String, int>>(
      future: _databaseService.getInventorySummary(_hospitalId!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                const SizedBox(height: 16),
                Text(
                  'Error loading summary',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        final summary = snapshot.data ?? {};
        final bloodTypes = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];
        final totalUnits = summary.values.fold(0, (sum, units) => sum + units);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.inventory, color: AppConstants.primaryColor, size: 32),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Total Blood Units',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                ),
                                Text(
                                  '$totalUnits units',
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: AppConstants.primaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Available Units by Blood Type',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 2.5,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: bloodTypes.length,
                itemBuilder: (context, index) {
                  final bloodType = bloodTypes[index];
                  final units = summary[bloodType] ?? 0;
                  return _buildBloodTypeSummaryCard(bloodType, units);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(String filter) {
    String message = 'No inventory items found';
    String buttonText = 'Add Blood Unit';
    IconData icon = Icons.inventory_outlined;

    switch (filter) {
      case 'available':
        message = 'No available blood units';
        break;
      default:
        message = 'No blood inventory yet';
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add blood units to your inventory to get started',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showAddInventoryDialog(),
            icon: const Icon(Icons.add),
            label: Text(buttonText),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryCard(Map<String, dynamic> item, {bool showExpirationWarning = false}) {
    final bloodType = item['bloodType'] as String? ?? '';
    final quantity = item['quantity'] as int? ?? 0;
    final batchNumber = item['batchNumber'] as String? ?? '';
    final status = item['status'] as String? ?? 'available';
    final donorName = item['donorName'] as String?;
    final expirationDate = (item['expirationDate'] as Timestamp?)?.toDate();
    final collectionDate = (item['collectionDate'] as Timestamp?)?.toDate();
    
    final isExpired = expirationDate != null && expirationDate.isBefore(DateTime.now());
    final isExpiringSoon = expirationDate != null && 
        !isExpired &&
        expirationDate.difference(DateTime.now()).inDays <= 7;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showInventoryDetails(item),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Blood Type Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      bloodType,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Batch: $batchNumber',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$quantity units • ${donorName ?? 'Anonymous donor'}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildStatusBadge(status, isExpired, isExpiringSoon),
                ],
              ),
              const SizedBox(height: 12),
              
              // Dates info
              Row(
                children: [
                  Expanded(
                    child: _buildDateInfo(
                      'Collected',
                      collectionDate,
                      Icons.calendar_today,
                      Colors.blue,
                    ),
                  ),
                  Expanded(
                    child: _buildDateInfo(
                      'Expires',
                      expirationDate,
                      Icons.access_time,
                      isExpired ? Colors.red : (isExpiringSoon ? Colors.orange : Colors.green),
                    ),
                  ),
                ],
              ),
              
              if (showExpirationWarning && isExpiringSoon)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning, size: 16, color: Colors.orange.shade600),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Expires in ${expirationDate.difference(DateTime.now()).inDays} days',
                          style: TextStyle(
                            color: Colors.orange.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _showInventoryDetails(item),
                    icon: const Icon(Icons.visibility, size: 16),
                    label: const Text('View'),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    onSelected: (value) => _handleInventoryAction(value, item),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, size: 18),
                            SizedBox(width: 8),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      if (status == 'available' && !isExpired)
                        const PopupMenuItem(
                          value: 'use',
                          child: Row(
                            children: [
                              Icon(Icons.check_circle, size: 18, color: Colors.green),
                              SizedBox(width: 8),
                              Text('Mark as Used'),
                            ],
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, size: 18, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, bool isExpired, bool isExpiringSoon) {
    Color color;
    String text;
    IconData icon;
    
    if (isExpired) {
      color = Colors.red;
      text = 'EXPIRED';
      icon = Icons.dangerous;
    } else if (isExpiringSoon) {
      color = Colors.orange;
      text = 'EXPIRING';
      icon = Icons.warning;
    } else {
      switch (status.toLowerCase()) {
        case 'available':
          color = Colors.green;
          text = 'AVAILABLE';
          icon = Icons.check_circle;
          break;
        case 'used':
          color = Colors.grey;
          text = 'USED';
          icon = Icons.check;
          break;
        case 'reserved':
          color = Colors.blue;
          text = 'RESERVED';
          icon = Icons.bookmark;
          break;
        default:
          color = Colors.grey;
          text = status.toUpperCase();
          icon = Icons.help_outline;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateInfo(String label, DateTime? date, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              Text(
                date != null ? _formatDate(date) : 'N/A',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBloodTypeSummaryCard(String bloodType, int units) {
    final isLowStock = units < 5;
    
    return Card(
      color: isLowStock ? Colors.red.shade50 : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  bloodType,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isLowStock ? Colors.red : AppConstants.primaryColor,
                  ),
                ),
                if (isLowStock) ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.warning,
                    size: 16,
                    color: Colors.red.shade600,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '$units units',
              style: TextStyle(
                fontSize: 14,
                color: isLowStock ? Colors.red.shade700 : Colors.grey[600],
                fontWeight: isLowStock ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
            if (isLowStock)
              Text(
                'Low Stock!',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.red.shade600,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _handleInventoryAction(String action, Map<String, dynamic> item) {
    switch (action) {
      case 'edit':
        _showEditInventoryDialog(item);
        break;
      case 'use':
        _markAsUsed(item['id']);
        break;
      case 'delete':
        _showDeleteConfirmation(item['id']);
        break;
    }
  }

  void _showAddInventoryDialog() {
    showDialog(
      context: context,
      builder: (context) => _AddInventoryDialog(
        onInventoryAdded: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Blood unit added successfully'),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }

  void _showEditInventoryDialog(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) => _AddInventoryDialog(
        item: item,
        onInventoryAdded: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Blood unit updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }

  void _showInventoryDetails(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) => _InventoryDetailsDialog(item: item),
    );
  }

  void _markAsUsed(String itemId) async {
    try {
      await _databaseService.updateInventoryItem(itemId, {
        'status': 'used',
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Blood unit marked as used'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating inventory: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteConfirmation(String itemId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Inventory Item'),
        content: const Text('Are you sure you want to delete this blood unit? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _databaseService.deleteInventoryItem(itemId);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Inventory item deleted successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error deleting item: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// Add/Edit Inventory Dialog
class _AddInventoryDialog extends StatefulWidget {
  final Map<String, dynamic>? item;
  final VoidCallback onInventoryAdded;

  const _AddInventoryDialog({
    this.item,
    required this.onInventoryAdded,
  });

  @override
  State<_AddInventoryDialog> createState() => _AddInventoryDialogState();
}

class _AddInventoryDialogState extends State<_AddInventoryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _batchNumberController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _donorNameController = TextEditingController();
  final _storageLocationController = TextEditingController();
  final _notesController = TextEditingController();
  
  String _selectedBloodType = 'A+';
  DateTime? _collectionDate;
  DateTime? _expirationDate;
  bool _isLoading = false;

  final DatabaseService _databaseService = DatabaseService();

  @override
  void initState() {
    super.initState();
    _batchNumberController.text = BloodInventoryItem.generateBatchNumber();
    
    if (widget.item != null) {
      _loadItemData();
    } else {
      // Set default dates for new items
      _collectionDate = DateTime.now();
      _expirationDate = DateTime.now().add(const Duration(days: 42));
    }
  }

  void _loadItemData() {
    final item = widget.item!;
    _batchNumberController.text = item['batchNumber'] ?? '';
    _quantityController.text = (item['quantity'] ?? 1).toString();
    _donorNameController.text = item['donorName'] ?? '';
    _storageLocationController.text = item['storageLocation'] ?? '';
    _notesController.text = item['notes'] ?? '';
    _selectedBloodType = item['bloodType'] ?? 'A+';
    
    if (item['collectionDate'] != null) {
      _collectionDate = (item['collectionDate'] as Timestamp).toDate();
    }
    if (item['expirationDate'] != null) {
      _expirationDate = (item['expirationDate'] as Timestamp).toDate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.item != null;
    
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 700),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  isEditing ? Icons.edit : Icons.add_circle,
                  color: AppConstants.primaryColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isEditing ? 'Edit Blood Unit' : 'Add Blood Unit',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    BloodGroupSelector(
                      selectedBloodGroup: _selectedBloodType,
                      onChanged: (bloodType) {
                        setState(() {
                          _selectedBloodType = bloodType ?? 'A+';
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _batchNumberController,
                      labelText: 'Batch Number',
                      hintText: 'e.g., BT123456',
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Batch number is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _quantityController,
                      labelText: 'Quantity (units)',
                      hintText: '1',
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Quantity is required';
                        }
                        final quantity = int.tryParse(value);
                        if (quantity == null || quantity <= 0) {
                          return 'Please enter a valid quantity';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _donorNameController,
                      labelText: 'Donor Name (optional)',
                      hintText: 'John Doe',
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _storageLocationController,
                      labelText: 'Storage Location (optional)',
                      hintText: 'Refrigerator A1, Shelf 2',
                    ),
                    const SizedBox(height: 16),
                    
                    _buildDateSelector(
                      'Collection Date',
                      _collectionDate,
                      (date) => setState(() => _collectionDate = date),
                      Icons.calendar_today,
                    ),
                    const SizedBox(height: 16),
                    
                    _buildDateSelector(
                      'Expiration Date',
                      _expirationDate,
                      (date) => setState(() => _expirationDate = date),
                      Icons.access_time,
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _notesController,
                      labelText: 'Notes (optional)',
                      hintText: 'Additional information...',
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: CustomButton(
                    text: isEditing ? 'Update' : 'Add Unit',
                    onPressed: _submitInventory,
                    isLoading: _isLoading,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector(String label, DateTime? date, Function(DateTime) onDateSelected, IconData icon) {
    return InkWell(
      onTap: () => _selectDate(onDateSelected, date),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.grey),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
                    date != null ? _formatDate(date) : 'Select date',
                    style: TextStyle(
                      fontSize: 16,
                      color: date != null ? Colors.black87 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  void _selectDate(Function(DateTime) onSelected, DateTime? initialDate) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    
    if (date != null) {
      onSelected(date);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _submitInventory() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_collectionDate == null || _expirationDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select collection and expiration dates'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final hospitalId = FirebaseAuth.instance.currentUser?.uid;
      print('DEBUG: Submit Inventory - Hospital ID: $hospitalId');
      
      if (hospitalId == null) throw 'Not logged in';

      final inventoryData = {
        'hospitalId': hospitalId,
        'bloodType': _selectedBloodType,
        'batchNumber': _batchNumberController.text.trim(),
        'quantity': int.parse(_quantityController.text.trim()),
        'donorName': _donorNameController.text.trim().isEmpty ? null : _donorNameController.text.trim(),
        'storageLocation': _storageLocationController.text.trim().isEmpty ? null : _storageLocationController.text.trim(),
        'collectionDate': _collectionDate!,
        'expirationDate': _expirationDate!,
        'notes': _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        'createdBy': hospitalId,
      };
      
      print('DEBUG: Submit Inventory - Inventory Data: $inventoryData');

      if (widget.item != null) {
        // Update existing item
        print('DEBUG: Updating existing inventory item with ID: ${widget.item!['id']}');
        await _databaseService.updateInventoryItem(
          widget.item!['id'],
          inventoryData,
        );
        print('DEBUG: Inventory item updated successfully');
      } else {
        // Create new item
        print('DEBUG: Creating new inventory item');
        final itemId = await _databaseService.addBloodInventoryItem(inventoryData);
        print('DEBUG: Inventory item created successfully with ID: $itemId');
      }

      Navigator.pop(context);
      widget.onInventoryAdded();
    } catch (e) {
      print('DEBUG: Error in _submitInventory: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
}

// Inventory Details Dialog
class _InventoryDetailsDialog extends StatelessWidget {
  final Map<String, dynamic> item;

  const _InventoryDetailsDialog({required this.item});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 500),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.inventory, color: AppConstants.primaryColor),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Blood Unit Details',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  _buildDetailRow('Blood Type', item['bloodType'] ?? 'N/A'),
                  _buildDetailRow('Batch Number', item['batchNumber'] ?? 'N/A'),
                  _buildDetailRow('Quantity', '${item['quantity'] ?? 0} units'),
                  _buildDetailRow('Status', item['status'] ?? 'N/A'),
                  _buildDetailRow('Donor Name', item['donorName'] ?? 'Anonymous'),
                  if (item['storageLocation'] != null)
                    _buildDetailRow('Storage Location', item['storageLocation']),
                  _buildDetailRow('Collection Date', _formatDate(item['collectionDate'])),
                  _buildDetailRow('Expiration Date', _formatDate(item['expirationDate'])),
                  _buildDetailRow('Added', _formatDate(item['createdAt'])),
                  if (item['notes'] != null && item['notes'].isNotEmpty)
                    _buildDetailRow('Notes', item['notes']),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 14),
          ),
          const Divider(),
        ],
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      DateTime dateTime;
      if (date is Timestamp) {
        dateTime = date.toDate();
      } else if (date is String) {
        dateTime = DateTime.parse(date);
      } else {
        return 'N/A';
      }
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    } catch (e) {
      return 'N/A';
    }
  }
}