import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MaintenanceSummaryScreen extends StatefulWidget {
  const MaintenanceSummaryScreen({super.key});

  @override
  State<MaintenanceSummaryScreen> createState() =>
      _MaintenanceSummaryScreenState();
}

class _MaintenanceSummaryScreenState extends State<MaintenanceSummaryScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return '-';
    DateTime date = timestamp.toDate();
    List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildResultCard(Map<String, dynamic> data, bool isOk) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      color: const Color(0xFFF3EDF7), // Ungu muda
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mesin: (${data['machineName'] ?? '-'})',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Item: ${data['checklistItem'] ?? '-'}',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade800),
            ),
            const SizedBox(height: 4),
            Text(
              'Standar: ${data['standard'] ?? '-'}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isOk ? 'Status: OK / Diperbaiki' : 'Status: NOT OK (OPEN)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                    color: isOk ? Colors.green.shade700 : Colors.red.shade700,
                  ),
                ),
                Text(
                  _formatDate(data['timestamp'] as Timestamp?),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Maintenance Summary',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db
            .collection('checklist_results')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError)
            return Center(child: Text('Error: ${snapshot.error}'));

          final allResults = snapshot.data?.docs ?? [];

          // Pisahin data jadi 2 kelompok
          final notOkResults = allResults
              .where(
                (doc) =>
                    (doc.data() as Map<String, dynamic>)['status'] == 'OPEN',
              )
              .toList();
          final okResults = allResults
              .where(
                (doc) => [
                  'OK',
                  'CLOSED',
                ].contains((doc.data() as Map<String, dynamic>)['status']),
              )
              .toList();

          return ListView(
            children: [
              // BLOK MERAH (NOT OK)
              ExpansionTile(
                initiallyExpanded: true,
                backgroundColor: Colors.transparent,
                collapsedBackgroundColor: const Color(0xFFF44336), // Merah
                title: Container(
                  color: const Color(0xFFF44336),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  child: Text(
                    'NOT OK (${notOkResults.length})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                children: notOkResults.isEmpty
                    ? [
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Tidak ada masalah.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ]
                    : notOkResults
                          .map(
                            (doc) => _buildResultCard(
                              doc.data() as Map<String, dynamic>,
                              false,
                            ),
                          )
                          .toList(),
              ),

              // BLOK HIJAU (OK / CLOSED)
              ExpansionTile(
                initiallyExpanded: true,
                backgroundColor: Colors.transparent,
                collapsedBackgroundColor: const Color(0xFF4CAF50), // Hijau
                title: Container(
                  color: const Color(0xFF4CAF50),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  child: Text(
                    'OK (${okResults.length})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                children: okResults.isEmpty
                    ? [
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Belum ada data OK.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ]
                    : okResults
                          .map(
                            (doc) => _buildResultCard(
                              doc.data() as Map<String, dynamic>,
                              true,
                            ),
                          )
                          .toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}
