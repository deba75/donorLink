import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../core/constants.dart';
import '../../../core/database_service.dart';

import 'pdf_download_stub.dart'
    if (dart.library.html) 'pdf_download_web.dart';

class MonthlyDonationsReportScreen extends StatefulWidget {
  const MonthlyDonationsReportScreen({Key? key}) : super(key: key);

  @override
  State<MonthlyDonationsReportScreen> createState() =>
      _MonthlyDonationsReportScreenState();
}

class _MonthlyDonationsReportScreenState
    extends State<MonthlyDonationsReportScreen> {
  DateTime _selectedMonth = DateTime.now();
  bool _isGenerating = false;

  Future<List<Map<String, dynamic>>> _getMonthlyDonations() async {
    final startOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final endOfMonth =
        DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0, 23, 59, 59);

    final snapshot = await FirebaseFirestore.instance
        .collection(DatabaseService.donationRecordsCollection)
        .where('donatedAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
        .where('donatedAt', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
        .where('status', isEqualTo: 'completed')
        .get();

    final donations = <Map<String, dynamic>>[];
    for (final doc in snapshot.docs) {
      final data = {'id': doc.id, ...doc.data()};

      // Fetch donor name
      final donorId = data['donorUid'] as String?;
      if (donorId != null) {
        try {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(donorId)
              .get();
          if (userDoc.exists) {
            data['donorName'] = userDoc.data()?['name'] ?? 'Unknown';
          }
        } catch (e) {
          data['donorName'] = 'Unknown';
        }
      }

      // Fetch hospital name
      final hospitalId = data['hospitalUid'] as String?;
      if (hospitalId != null) {
        try {
          final hospitalDoc = await FirebaseFirestore.instance
              .collection(DatabaseService.hospitalProfilesCollection)
              .doc(hospitalId)
              .get();
          if (hospitalDoc.exists) {
            data['hospitalName'] = hospitalDoc.data()?['name'] ?? 'Unknown';
          }
        } catch (e) {
          data['hospitalName'] = 'Unknown';
        }
      }

      donations.add(data);
    }

    // Sort by date
    donations.sort((a, b) {
      final aDate = (a['donatedAt'] as Timestamp?)?.toDate();
      final bDate = (b['donatedAt'] as Timestamp?)?.toDate();
      if (aDate == null || bDate == null) return 0;
      return bDate.compareTo(aDate);
    });

    return donations;
  }

  Future<int> _getNewDonorsCount() async {
    final startOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final endOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0, 23, 59, 59);
    
    try {
      final newDonorsSnapshot = await FirebaseFirestore.instance
          .collection(DatabaseService.donorProfilesCollection)
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
          .get();
      return newDonorsSnapshot.size;
    } catch (e) {
      print('Error getting new donors count: $e');
      return 0;
    }
  }

  Future<void> _downloadReport(List<Map<String, dynamic>> donations) async {
    setState(() {
      _isGenerating = true;
    });

    try {
      final monthName = DateFormat('MMMM yyyy').format(_selectedMonth);
      final fileName = 'donations_report_${DateFormat('MMMM_yyyy').format(_selectedMonth).toLowerCase()}';

      // Generate PDF
      final pdf = pw.Document();

      // Calculate statistics
      final totalDonations = donations.length;
      
      // Calculate highest demanding blood type
      final bloodTypeCounts = <String, int>{};
      for (final donation in donations) {
        final bloodType = donation['bloodType'] as String? ?? 'N/A';
        bloodTypeCounts[bloodType] = (bloodTypeCounts[bloodType] ?? 0) + 1;
      }
      final highestDemandingBlood = bloodTypeCounts.isEmpty 
          ? 'N/A' 
          : bloodTypeCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
      
      // Get new donors count for this month
      final startOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
      final endOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0, 23, 59, 59);
      final newDonorsSnapshot = await FirebaseFirestore.instance
          .collection(DatabaseService.donorProfilesCollection)
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
          .get();
      final newDonorsCount = newDonorsSnapshot.size;

      // Add PDF pages
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return [
              // Header
              pw.Header(
                level: 0,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'DonorLink',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.red700,
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Monthly Donations Report',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      monthName,
                      style: pw.TextStyle(
                        fontSize: 16,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.Divider(thickness: 2),
                  ],
                ),
              ),

              // Summary section
              pw.SizedBox(height: 20),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  _buildPdfSummaryCard('Total Donations', totalDonations.toString()),
                  _buildPdfSummaryCard('Highest Demand', highestDemandingBlood),
                  _buildPdfSummaryCard('New Donors', newDonorsCount.toString()),
                ],
              ),

              pw.SizedBox(height: 30),

              // Donations table
              pw.Text(
                'Donation Details',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),

              donations.isEmpty
                  ? pw.Center(
                      child: pw.Padding(
                        padding: const pw.EdgeInsets.all(40),
                        child: pw.Text(
                          'No donations recorded for this month',
                          style: pw.TextStyle(
                            fontSize: 14,
                            color: PdfColors.grey,
                          ),
                        ),
                      ),
                    )
                  : pw.Table(
                      border: pw.TableBorder.all(color: PdfColors.grey300),
                      columnWidths: {
                        0: const pw.FlexColumnWidth(2),
                        1: const pw.FlexColumnWidth(2),
                        2: const pw.FlexColumnWidth(1.5),
                        3: const pw.FlexColumnWidth(2),
                        4: const pw.FlexColumnWidth(1.5),
                      },
                      children: [
                        // Header row
                        pw.TableRow(
                          decoration: const pw.BoxDecoration(
                            color: PdfColors.red50,
                          ),
                          children: [
                            _buildTableCell('Date & Time', isHeader: true),
                            _buildTableCell('Donor Name', isHeader: true),
                            _buildTableCell('Blood Type', isHeader: true),
                            _buildTableCell('Hospital', isHeader: true),
                            _buildTableCell('Quantity', isHeader: true),
                          ],
                        ),
                        // Data rows
                        ...donations.map((donation) {
                          final date = (donation['donatedAt'] as Timestamp?)?.toDate();
                          final dateStr = date != null
                              ? DateFormat('dd/MM/yyyy\nHH:mm').format(date)
                              : 'N/A';

                          return pw.TableRow(
                            children: [
                              _buildTableCell(dateStr),
                              _buildTableCell(donation['donorName'] ?? 'Unknown'),
                              _buildTableCell(donation['bloodType'] ?? 'N/A'),
                              _buildTableCell(donation['hospitalName'] ?? 'Unknown'),
                              _buildTableCell('${donation['quantity'] ?? 'N/A'} ml'),
                            ],
                          );
                        }).toList(),
                      ],
                    ),

              pw.SizedBox(height: 30),

              // Footer
              pw.Divider(),
              pw.SizedBox(height: 10),
              pw.Text(
                'Generated on ${DateFormat('dd MMMM yyyy HH:mm').format(DateTime.now())}',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey600,
                ),
              ),
            ];
          },
        ),
      );

      // Save/Download PDF
      final pdfBytes = await pdf.save();
      
      if (kIsWeb) {
        // Web: Direct download
        await downloadPdfWeb(pdfBytes, '$fileName.pdf');
      } else {
        // Mobile: Show dialog with option to view/share
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Row(
                children: [
                  Icon(Icons.picture_as_pdf, color: AppConstants.primaryColor),
                  const SizedBox(width: 8),
                  const Text('PDF Generated'),
                ],
              ),
              content: const Text(
                'PDF report has been generated successfully. On mobile devices, you can view the PDF by using the web version or save it to your device storage.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF report generated: $fileName.pdf'),
            duration: const Duration(seconds: 3),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  pw.Widget _buildPdfSummaryCard(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.red700,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 12,
              color: PdfColors.grey700,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTableCell(String text, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 11 : 10,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: isHeader ? PdfColors.grey900 : PdfColors.grey800,
        ),
        textAlign: isHeader ? pw.TextAlign.center : pw.TextAlign.left,
      ),
    );
  }

  void _selectMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
    );

    if (picked != null) {
      setState(() {
        _selectedMonth = picked;
      });
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return DateFormat('dd/MM/yyyy HH:mm').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Donations Report'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: _selectMonth,
            tooltip: 'Select Month',
          ),
        ],
      ),
      body: Column(
        children: [
          // Month selector
          Container(
            padding: const EdgeInsets.all(16),
            color: AppConstants.primaryColor.withOpacity(0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_month,
                        color: AppConstants.primaryColor),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('MMMM yyyy').format(_selectedMonth),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.primaryColor,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () {
                        setState(() {
                          _selectedMonth = DateTime(
                            _selectedMonth.year,
                            _selectedMonth.month - 1,
                          );
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: _selectedMonth.month >= DateTime.now().month &&
                              _selectedMonth.year >= DateTime.now().year
                          ? null
                          : () {
                              setState(() {
                                _selectedMonth = DateTime(
                                  _selectedMonth.year,
                                  _selectedMonth.month + 1,
                                );
                              });
                            },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Donations list
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              key: ValueKey(_selectedMonth),
              future: _getMonthlyDonations(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text('Error: ${snapshot.error}'),
                      ],
                    ),
                  );
                }

                final donations = snapshot.data ?? [];

                if (donations.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inbox,
                            size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          'No donations in ${DateFormat('MMMM yyyy').format(_selectedMonth)}',
                          style: const TextStyle(
                              fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                // Calculate statistics for UI
                final bloodTypeCounts = <String, int>{};
                for (final donation in donations) {
                  final bloodType = donation['bloodType'] as String? ?? 'N/A';
                  bloodTypeCounts[bloodType] = (bloodTypeCounts[bloodType] ?? 0) + 1;
                }
                final highestDemandingBlood = bloodTypeCounts.isEmpty 
                    ? 'N/A' 
                    : bloodTypeCounts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
                
                return Column(
                  children: [
                    // Summary cards
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: FutureBuilder<int>(
                        future: _getNewDonorsCount(),
                        builder: (context, newDonorsSnapshot) {
                          final newDonorsCount = newDonorsSnapshot.data ?? 0;
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildSummaryItem(
                                'Total Donations',
                                donations.length.toString(),
                                Icons.volunteer_activism,
                                Colors.red,
                              ),
                              _buildSummaryItem(
                                'Highest Demand',
                                highestDemandingBlood,
                                Icons.bloodtype,
                                Colors.orange,
                              ),
                              _buildSummaryItem(
                                'New Donors',
                                newDonorsCount.toString(),
                                Icons.person_add,
                                Colors.green,
                              ),
                            ],
                          );
                        },
                      ),
                    ),

                    // Donations list
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: donations.length,
                        itemBuilder: (context, index) {
                          final donation = donations[index];
                          final date =
                              (donation['donatedAt'] as Timestamp?)?.toDate();

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppConstants.primaryColor
                                    .withOpacity(0.1),
                                child: Text(
                                  donation['bloodType'] ?? 'N/A',
                                  style: TextStyle(
                                    color: AppConstants.primaryColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              title: Text(
                                donation['donorName'] ?? 'Unknown Donor',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      'Hospital: ${donation['hospitalName'] ?? 'Unknown'}'),
                                  Text('Date: ${_formatDate(date)}'),
                                  Text(
                                      'Quantity: ${donation['quantity'] ?? 'N/A'} ml'),
                                ],
                              ),
                              isThreeLine: true,
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Completed',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isGenerating
            ? null
            : () async {
                final donations = await _getMonthlyDonations();
                if (donations.isEmpty) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No donations to export'),
                      ),
                    );
                  }
                  return;
                }
                await _downloadReport(donations);
              },
        icon: _isGenerating
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.picture_as_pdf),
        label: Text(_isGenerating ? 'Generating...' : 'Download PDF'),
        backgroundColor: AppConstants.primaryColor,
      ),
    );
  }

  Widget _buildSummaryItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}
