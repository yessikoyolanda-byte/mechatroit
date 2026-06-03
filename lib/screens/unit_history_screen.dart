import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class UnitHistoryScreen extends StatefulWidget {
  const UnitHistoryScreen({super.key});

  @override
  State<UnitHistoryScreen> createState() => _UnitHistoryScreenState();
}

class _UnitHistoryScreenState extends State<UnitHistoryScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final NumberFormat _numFormat = NumberFormat('#,##0.00', 'id_ID');

  final TextEditingController _searchController = TextEditingController();
  String _searchedTruckId = '';
  bool _isSearching = false;

  void _searchTruck() {
    String input = _searchController.text.trim().toUpperCase();
    if (input.isNotEmpty) {
      setState(() {
        _searchedTruckId = input;
        _isSearching = true;
      });
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    return "${duration.inHours}j ${twoDigitMinutes}m";
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    bool isMobile = screenWidth < 600;

    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Unit History',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pelacakan Rekam Jejak Unit',
                  style: TextStyle(
                    fontSize: isMobile ? 18 : 22,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Masukkan Plat Nomor untuk melihat detail perjalanan.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 20),

                // Search Bar Responsive
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      const Icon(Icons.search, color: Colors.grey, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            hintText: isMobile
                                ? 'Plat Nomor...'
                                : 'Contoh: MDT53 atau SMA017',
                            hintStyle: const TextStyle(fontSize: 13),
                            border: InputBorder.none,
                          ),
                          onSubmitted: (_) => _searchTruck(),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _searchTruck,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF673AB7),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 12 : 24,
                            vertical: 12,
                          ),
                        ),
                        child: Text(
                          isMobile ? 'CARI' : 'CARI UNIT',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (!_isSearching)
                  const Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.manage_search_rounded,
                            size: 60,
                            color: Colors.black12,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Ketik plat nomor di atas untuk mulai pencarian.',
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: _db
                          .collection('hauling_wp')
                          .where('TRUCK_ID', isEqualTo: _searchedTruckId)
                          .snapshots(),
                      builder: (context, snapshotWP) {
                        return StreamBuilder<QuerySnapshot>(
                          stream: _db
                              .collection('hauling_port')
                              .where('TRUCK_ID', isEqualTo: _searchedTruckId)
                              .snapshots(),
                          builder: (context, snapshotPort) {
                            if (snapshotWP.connectionState ==
                                    ConnectionState.waiting ||
                                snapshotPort.connectionState ==
                                    ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            List<Map<String, dynamic>> allTrips = [];
                            double totalTonaseBawa = 0;
                            double totalTonaseSampai = 0;

                            var wpDocs = snapshotWP.data?.docs.toList() ?? [];
                            var portDocs =
                                snapshotPort.data?.docs.toList() ?? [];
                            portDocs.sort(
                              (a, b) => (a['timestamp'] as Timestamp).compareTo(
                                b['timestamp'],
                              ),
                            );

                            for (var wp in wpDocs) {
                              var wpData = wp.data() as Map<String, dynamic>;
                              if (wpData['timestamp'] == null) continue;

                              DateTime wpTime =
                                  (wpData['timestamp'] as Timestamp).toDate();
                              double wpNetto =
                                  (wpData['NETTO_KG'] ?? 0).toDouble() / 1000.0;
                              String transporter =
                                  (wpData['TRANSPORTER'] ?? 'UNKNOWN')
                                      .toString();

                              totalTonaseBawa += wpNetto;

                              var matchingPort = portDocs.where((p) {
                                var pData = p.data() as Map<String, dynamic>;
                                if (pData['timestamp'] == null) return false;
                                DateTime pTime =
                                    (pData['timestamp'] as Timestamp).toDate();
                                return pTime.isAfter(wpTime);
                              }).toList();

                              DateTime? portTime;
                              double? portNetto;
                              Duration? cycleTime;

                              if (matchingPort.isNotEmpty) {
                                var firstMatch =
                                    matchingPort.first.data()
                                        as Map<String, dynamic>;
                                portTime =
                                    (firstMatch['timestamp'] as Timestamp)
                                        .toDate();
                                double currentPortNetto =
                                    (firstMatch['NETTO_KG'] ?? 0).toDouble() /
                                    1000.0;
                                portNetto = currentPortNetto;
                                cycleTime = portTime.difference(wpTime);
                                totalTonaseSampai += currentPortNetto;
                              }

                              allTrips.add({
                                'transporter': transporter,
                                'wpTime': wpTime,
                                'wpNetto': wpNetto,
                                'portTime': portTime,
                                'portNetto': portNetto,
                                'cycleTime': cycleTime,
                              });
                            }

                            allTrips.sort(
                              (a, b) => b['wpTime'].compareTo(a['wpTime']),
                            );

                            if (allTrips.isEmpty) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.warning_amber_rounded,
                                      size: 60,
                                      color: Colors.orangeAccent,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Truk "$_searchedTruckId" tidak ditemukan.',
                                      style: const TextStyle(
                                        color: Colors.grey,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Kartu Rekap Responsive
                                Container(
                                  padding: EdgeInsets.all(isMobile ? 12 : 20),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF673AB7),
                                        Color(0xFF512DA8),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: isMobile
                                      // Susunan HP (2 Baris)
                                      ? Column(
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'Total Ritase',
                                                      style: TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 10,
                                                      ),
                                                    ),
                                                    Text(
                                                      '${allTrips.length}x',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 20,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.end,
                                                  children: [
                                                    const Text(
                                                      'Muat (WP)',
                                                      style: TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 10,
                                                      ),
                                                    ),
                                                    Text(
                                                      '${_numFormat.format(totalTonaseBawa)} MT',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            const Divider(
                                              color: Colors.white30,
                                              height: 20,
                                            ),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'Bongkar (Port)',
                                                      style: TextStyle(
                                                        color: Colors.white70,
                                                        fontSize: 10,
                                                      ),
                                                    ),
                                                    Text(
                                                      '${_numFormat.format(totalTonaseSampai)} MT',
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ],
                                        )
                                      // Susunan Desktop (1 Baris)
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceAround,
                                          children: [
                                            Column(
                                              children: [
                                                const Text(
                                                  'Total Ritase',
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                Text(
                                                  '${allTrips.length}x',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 24,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Container(
                                              width: 1,
                                              height: 40,
                                              color: Colors.white30,
                                            ),
                                            Column(
                                              children: [
                                                const Text(
                                                  'Total Muat (WP)',
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                Text(
                                                  '${_numFormat.format(totalTonaseBawa)} MT',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 22,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Container(
                                              width: 1,
                                              height: 40,
                                              color: Colors.white30,
                                            ),
                                            Column(
                                              children: [
                                                const Text(
                                                  'Total Bongkar (Port)',
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                Text(
                                                  '${_numFormat.format(totalTonaseSampai)} MT',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 22,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'Histori Perjalanan:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                Expanded(
                                  child: ListView.builder(
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: allTrips.length,
                                    itemBuilder: (context, index) {
                                      var trip = allTrips[index];
                                      bool isCompleted =
                                          trip['portTime'] != null;

                                      return Card(
                                        margin: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          side: BorderSide(
                                            color: Colors.grey.shade200,
                                          ),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(12.0),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 55,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 8,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey.shade100,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Column(
                                                  children: [
                                                    Text(
                                                      DateFormat('dd').format(
                                                        trip['wpTime']
                                                            as DateTime,
                                                      ),
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 16,
                                                        color: Color(
                                                          0xFF673AB7,
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      DateFormat('MMM').format(
                                                        trip['wpTime']
                                                            as DateTime,
                                                      ),
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        color: Colors.grey,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 12),

                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'WP',
                                                      style: TextStyle(
                                                        fontSize: 9,
                                                        color: Colors.grey,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    Text(
                                                      DateFormat(
                                                        'HH:mm',
                                                      ).format(
                                                        trip['wpTime']
                                                            as DateTime,
                                                      ),
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                    Text(
                                                      '${_numFormat.format(trip['wpNetto'])} MT',
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        color: Colors.grey,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),

                                              const Icon(
                                                Icons.arrow_forward_rounded,
                                                color: Colors.grey,
                                                size: 14,
                                              ),
                                              const SizedBox(width: 12),

                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'PORT',
                                                      style: TextStyle(
                                                        fontSize: 9,
                                                        color: Colors.grey,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    if (isCompleted) ...[
                                                      Text(
                                                        DateFormat(
                                                          'HH:mm',
                                                        ).format(
                                                          trip['portTime']
                                                              as DateTime,
                                                        ),
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 14,
                                                          color: Color(
                                                            0xFF00897B,
                                                          ),
                                                        ),
                                                      ),
                                                      Text(
                                                        '${_numFormat.format(trip['portNetto'])} MT',
                                                        style: const TextStyle(
                                                          fontSize: 10,
                                                          color: Colors.grey,
                                                        ),
                                                      ),
                                                    ] else ...[
                                                      const Text(
                                                        'OTW',
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 14,
                                                          color: Color(
                                                            0xFFFF9800,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),

                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: isCompleted
                                                      ? const Color(
                                                          0xFF4CAF50,
                                                        ).withOpacity(0.1)
                                                      : const Color(
                                                          0xFFFF9800,
                                                        ).withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  isCompleted
                                                      ? _formatDuration(
                                                          trip['cycleTime']
                                                              as Duration,
                                                        )
                                                      : 'PROSES',
                                                  style: TextStyle(
                                                    color: isCompleted
                                                        ? const Color(
                                                            0xFF4CAF50,
                                                          )
                                                        : const Color(
                                                            0xFFFF9800,
                                                          ),
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 10,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
