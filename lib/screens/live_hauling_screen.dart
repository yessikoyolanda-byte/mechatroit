import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LiveHaulingScreen extends StatefulWidget {
  const LiveHaulingScreen({super.key});

  @override
  State<LiveHaulingScreen> createState() => _LiveHaulingScreenState();
}

class _LiveHaulingScreenState extends State<LiveHaulingScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Fungsi manual buat format tanggal biar gak butuh library tambahan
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
    String day = date.day.toString();
    String month = months[date.month - 1];
    String hour = date.hour.toString().padLeft(2, '0');
    String minute = date.minute.toString().padLeft(2, '0');
    return '$day $month, $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Live Hauling Monitor',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // STREAM BUILDER UTAMA
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('hauling_trips')
                  .where('status', isEqualTo: 'ON_TRIP_TO_PORT')
                  .orderBy('timeDepartWashingPlant', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final allTrips = snapshot.data?.docs ?? [];

                // ==========================================
                // LOGIKA MENGHITUNG SUMMARY CARD REAL-TIME
                // ==========================================
                Map<String, Map<String, dynamic>> summaryData = {};
                int totalGlobalUnits = 0;
                double totalGlobalTon = 0;

                for (var doc in allTrips) {
                  final data = doc.data() as Map<String, dynamic>;
                  String company = data['haulerCompany'] ?? 'UNKNOWN';
                  // Ambil berat (kg), konversi ke Ton
                  double nettoTon =
                      ((data['netWeightWashingPlant'] ?? 0) as num) / 1000.0;

                  if (!summaryData.containsKey(company)) {
                    summaryData[company] = {'unit': 0, 'ton': 0.0};
                  }
                  summaryData[company]!['unit'] += 1;
                  summaryData[company]!['ton'] += nettoTon;

                  totalGlobalUnits += 1;
                  totalGlobalTon += nettoTon;
                }

                // ==========================================
                // LOGIKA FILTER PENCARIAN
                // ==========================================
                final filteredTrips = allTrips.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final unitId = (data['unitId'] ?? '')
                      .toString()
                      .toLowerCase();
                  final driver = (data['driverName'] ?? '')
                      .toString()
                      .toLowerCase();
                  return unitId.contains(_searchQuery.toLowerCase()) ||
                      driver.contains(_searchQuery.toLowerCase());
                }).toList();

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // --- SUMMARY CARD ---
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Summary (Menuju Port)',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...summaryData.entries.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 4.0),
                                child: Text(
                                  '${entry.key}: ${entry.value['unit']} unit (${entry.value['ton'].toStringAsFixed(2)} Ton)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                              );
                            }),
                            const Divider(thickness: 1, height: 20),
                            Text(
                              'Total: $totalGlobalUnits unit (${totalGlobalTon.toStringAsFixed(2)} Ton)',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- SEARCH BAR ---
                    TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value),
                      decoration: InputDecoration(
                        hintText: 'Cari No. Unit, Driver, atau...',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.grey,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- LIST KENDARAAN ---
                    if (filteredTrips.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 20),
                        child: Center(
                          child: Text('Data trip tidak ditemukan.'),
                        ),
                      ),

                    ...filteredTrips.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      double nettoTon =
                          ((data['netWeightWashingPlant'] ?? 0) as num) /
                          1000.0;

                      return Card(
                        elevation: 1,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    data['unitId'] ?? 'Unknown',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF333333),
                                    ),
                                  ),
                                  Text(
                                    'On trip to port',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                data['driverName'] ?? 'Unknown Driver',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Berangkat: ${_formatDate(data['timeDepartWashingPlant'] as Timestamp?)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'WP Netto: ${nettoTon.toStringAsFixed(2)} T',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
