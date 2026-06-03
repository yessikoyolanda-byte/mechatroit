import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HaulingTripsScreen extends StatefulWidget {
  const HaulingTripsScreen({super.key});

  @override
  State<HaulingTripsScreen> createState() => _HaulingTripsScreenState();
}

class _HaulingTripsScreenState extends State<HaulingTripsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final NumberFormat _numFormat = NumberFormat('#,##0.00', 'id_ID');

  DateTime _selectedDate = DateTime.now();

  String _selectedTransporter = 'Semua PT';
  String _sortBy = 'Waktu Terbaru';

  // Fungsi buat nentuin awal shift (Jam 06:00 pagi)
  DateTime _getShiftStart(DateTime time) {
    if (time.hour >= 6) {
      return DateTime(time.year, time.month, time.day, 6, 0, 0);
    } else {
      DateTime yesterday = time.subtract(const Duration(days: 1));
      return DateTime(yesterday.year, yesterday.month, yesterday.day, 6, 0, 0);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024, 10, 1),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF673AB7),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _selectedTransporter = 'Semua PT';
      });
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    return "${duration.inHours} Jam $twoDigitMinutes Mnt";
  }

  @override
  Widget build(BuildContext context) {
    // ======================================================================
    // LOGIKA DEWA: 7 HARI KE BELAKANG (WEEK TO DATE)
    // ======================================================================
    DateTime currentShiftStart = _getShiftStart(_selectedDate);
    DateTime shiftEnd = currentShiftStart.add(const Duration(days: 1));

    // Tarik data persis 7 hari ke belakang dari batas akhir shift hari ini
    DateTime shiftStart = shiftEnd.subtract(const Duration(days: 7));

    bool isToday = currentShiftStart == _getShiftStart(DateTime.now());

    double screenWidth = MediaQuery.of(context).size.width;
    bool isMobile = screenWidth < 800;

    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Hauling Trips',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: TextButton.icon(
              onPressed: () => _selectDate(context),
              icon: const Icon(
                Icons.calendar_month_rounded,
                color: Colors.white,
                size: 18,
              ),
              label: Text(
                // Tombol atas tetep nunjukin tanggal patokan terakhirnya
                DateFormat('dd MMM yyyy').format(currentShiftStart),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daftar Ritase (7 Hari Terakhir)',
                  style: TextStyle(
                    fontSize: isMobile ? 18 : 22,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  // Keterangan Rentang Waktu WTD (Week To Date)
                  isToday
                      ? 'Live Update WTD: ${DateFormat('dd MMM').format(shiftStart)} - ${DateFormat('dd MMM yyyy').format(currentShiftStart)}'
                      : 'Historical WTD: ${DateFormat('dd MMM').format(shiftStart)} - ${DateFormat('dd MMM yyyy').format(currentShiftStart)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isToday ? Colors.green : Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),

                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _db
                        .collection('hauling_wp')
                        .where('timestamp', isGreaterThanOrEqualTo: shiftStart)
                        .where('timestamp', isLessThan: shiftEnd)
                        .snapshots(),
                    builder: (context, snapshotWP) {
                      return StreamBuilder<QuerySnapshot>(
                        // Kita kasih napas 12 jam ekstra buat truk yang baru nyampe Port di hari ke-8 pagi
                        stream: _db
                            .collection('hauling_port')
                            .where(
                              'timestamp',
                              isGreaterThanOrEqualTo: shiftStart,
                            )
                            .where(
                              'timestamp',
                              isLessThan: shiftEnd.add(
                                const Duration(hours: 12),
                              ),
                            )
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
                          Set<String> uniquePTs = {};

                          var wpDocs = snapshotWP.data?.docs.toList() ?? [];
                          var portDocs = snapshotPort.data?.docs.toList() ?? [];

                          // Urutin data Port dari yang paling lama ke terbaru biar Algoritma Matching-nya presisi!
                          portDocs.sort(
                            (a, b) => (a['timestamp'] as Timestamp).compareTo(
                              b['timestamp'],
                            ),
                          );

                          for (var wp in wpDocs) {
                            var wpData = wp.data() as Map<String, dynamic>;
                            if (wpData['timestamp'] == null) continue;

                            String truckId = (wpData['TRUCK_ID'] ?? '')
                                .toString();
                            DateTime wpTime = (wpData['timestamp'] as Timestamp)
                                .toDate();
                            double wpNetto =
                                (wpData['NETTO_KG'] ?? 0).toDouble() / 1000.0;
                            String transporter =
                                (wpData['TRANSPORTER'] ?? 'UNKNOWN')
                                    .toString()
                                    .trim();

                            if (transporter.isNotEmpty)
                              uniquePTs.add(transporter);

                            // Cari data Port yang ID Truknya SAMA dan Waktunya SETELAH dia berangkat dari WP
                            var matchingPort = portDocs.where((p) {
                              var pData = p.data() as Map<String, dynamic>;
                              if (pData['timestamp'] == null ||
                                  pData['TRUCK_ID'].toString() != truckId)
                                return false;
                              DateTime pTime = (pData['timestamp'] as Timestamp)
                                  .toDate();
                              return pTime.isAfter(wpTime);
                            }).toList();

                            DateTime? portTime;
                            double? portNetto;
                            Duration? cycleTime;

                            // Karena data Port udah diurutin, data pertama yang ketemu pasti pasangannya yang bener!
                            if (matchingPort.isNotEmpty) {
                              var firstMatch =
                                  matchingPort.first.data()
                                      as Map<String, dynamic>;
                              portTime = (firstMatch['timestamp'] as Timestamp)
                                  .toDate();
                              portNetto =
                                  (firstMatch['NETTO_KG'] ?? 0).toDouble() /
                                  1000.0;
                              cycleTime = portTime.difference(wpTime);
                            }

                            allTrips.add({
                              'truckId': truckId,
                              'transporter': transporter,
                              'wpTime': wpTime,
                              'wpNetto': wpNetto,
                              'portTime': portTime,
                              'portNetto': portNetto,
                              'cycleTime': cycleTime,
                            });
                          }

                          List<String> ptDropdownList = [
                            'Semua PT',
                            ...uniquePTs.toList()..sort(),
                          ];

                          String effectiveTransporter =
                              ptDropdownList.contains(_selectedTransporter)
                              ? _selectedTransporter
                              : 'Semua PT';

                          List<Map<String, dynamic>> displayedTrips = allTrips;

                          // Eksekusi Filter
                          if (effectiveTransporter != 'Semua PT') {
                            displayedTrips = displayedTrips
                                .where(
                                  (trip) =>
                                      trip['transporter'] ==
                                      effectiveTransporter,
                                )
                                .toList();
                          }

                          // Eksekusi Sorting
                          if (_sortBy == 'Waktu Terbaru') {
                            displayedTrips.sort(
                              (a, b) => b['wpTime'].compareTo(a['wpTime']),
                            );
                          } else if (_sortBy == 'Nama PT (A-Z)') {
                            displayedTrips.sort((a, b) {
                              int ptCompare = a['transporter'].compareTo(
                                b['transporter'],
                              );
                              if (ptCompare != 0) return ptCompare;
                              return b['wpTime'].compareTo(a['wpTime']);
                            });
                          }

                          return Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                child: isMobile
                                    ? Column(
                                        children: [
                                          _buildFilterDropdown(
                                            'Filter PT',
                                            effectiveTransporter,
                                            ptDropdownList,
                                            (val) => setState(
                                              () => _selectedTransporter = val!,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          _buildFilterDropdown(
                                            'Urutkan',
                                            _sortBy,
                                            ['Waktu Terbaru', 'Nama PT (A-Z)'],
                                            (val) =>
                                                setState(() => _sortBy = val!),
                                          ),
                                        ],
                                      )
                                    : Row(
                                        children: [
                                          Expanded(
                                            child: _buildFilterDropdown(
                                              'Filter PT',
                                              effectiveTransporter,
                                              ptDropdownList,
                                              (val) => setState(
                                                () =>
                                                    _selectedTransporter = val!,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildFilterDropdown(
                                              'Urutkan',
                                              _sortBy,
                                              [
                                                'Waktu Terbaru',
                                                'Nama PT (A-Z)',
                                              ],
                                              (val) => setState(
                                                () => _sortBy = val!,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 16),

                              Expanded(
                                child: displayedTrips.isEmpty
                                    ? const Center(
                                        child: Text(
                                          'Belum ada data untuk periode 7 hari ini.',
                                          style: TextStyle(color: Colors.grey),
                                        ),
                                      )
                                    : ListView.builder(
                                        physics: const BouncingScrollPhysics(),
                                        itemCount: displayedTrips.length,
                                        itemBuilder: (context, index) {
                                          var trip = displayedTrips[index];
                                          bool isCompleted =
                                              trip['portTime'] != null;

                                          // Tanggal berangkat kita tampilin biar gak bingung karena datanya 7 hari
                                          String tglBerangkat = DateFormat(
                                            'dd MMM',
                                          ).format(trip['wpTime']);

                                          if (isMobile) {
                                            return Card(
                                              margin: const EdgeInsets.only(
                                                bottom: 12,
                                              ),
                                              elevation: 2,
                                              shadowColor: Colors.black12,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                              child: Padding(
                                                padding: const EdgeInsets.all(
                                                  16.0,
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Row(
                                                          children: [
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets.all(
                                                                    10,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color:
                                                                    isCompleted
                                                                    ? const Color(
                                                                        0xFF00897B,
                                                                      ).withOpacity(
                                                                        0.1,
                                                                      )
                                                                    : const Color(
                                                                        0xFFFF9800,
                                                                      ).withOpacity(
                                                                        0.1,
                                                                      ),
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                              child: Icon(
                                                                isCompleted
                                                                    ? Icons
                                                                          .check_circle_rounded
                                                                    : Icons
                                                                          .local_shipping_rounded,
                                                                color:
                                                                    isCompleted
                                                                    ? const Color(
                                                                        0xFF00897B,
                                                                      )
                                                                    : const Color(
                                                                        0xFFFF9800,
                                                                      ),
                                                                size: 20,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              width: 12,
                                                            ),
                                                            Column(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .start,
                                                              children: [
                                                                Text(
                                                                  trip['truckId'],
                                                                  style: const TextStyle(
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    fontSize:
                                                                        18,
                                                                  ),
                                                                ),
                                                                Text(
                                                                  trip['transporter'],
                                                                  style: TextStyle(
                                                                    fontSize:
                                                                        11,
                                                                    color: Colors
                                                                        .grey
                                                                        .shade600,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ],
                                                        ),
                                                        Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .end,
                                                          children: [
                                                            Text(
                                                              tglBerangkat,
                                                              style: const TextStyle(
                                                                fontSize: 10,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color:
                                                                    Colors.grey,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              height: 4,
                                                            ),
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        10,
                                                                    vertical: 6,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color:
                                                                    isCompleted
                                                                    ? const Color(
                                                                        0xFF4CAF50,
                                                                      ).withOpacity(
                                                                        0.1,
                                                                      )
                                                                    : const Color(
                                                                        0xFFFF9800,
                                                                      ).withOpacity(
                                                                        0.1,
                                                                      ),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      20,
                                                                    ),
                                                              ),
                                                              child: Text(
                                                                isCompleted
                                                                    ? 'SELESAI'
                                                                    : 'PROSES',
                                                                style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 10,
                                                                  color:
                                                                      isCompleted
                                                                      ? const Color(
                                                                          0xFF4CAF50,
                                                                        )
                                                                      : const Color(
                                                                          0xFFFF9800,
                                                                        ),
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 16),
                                                    const Divider(
                                                      height: 1,
                                                      color: Colors.black12,
                                                    ),
                                                    const SizedBox(height: 16),
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            const Text(
                                                              'Timbang WP',
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                color:
                                                                    Colors.grey,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              height: 4,
                                                            ),
                                                            Text(
                                                              DateFormat(
                                                                'HH:mm',
                                                              ).format(
                                                                trip['wpTime'],
                                                              ),
                                                              style: const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 20,
                                                                color: Color(
                                                                  0xFF673AB7,
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              height: 2,
                                                            ),
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        6,
                                                                    vertical: 2,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color: Colors
                                                                    .grey
                                                                    .shade100,
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      4,
                                                                    ),
                                                              ),
                                                              child: Text(
                                                                '${_numFormat.format(trip['wpNetto'])} MT',
                                                                style: const TextStyle(
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: Colors
                                                                      .black87,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        Column(
                                                          children: [
                                                            const Icon(
                                                              Icons
                                                                  .arrow_forward_rounded,
                                                              color:
                                                                  Colors.grey,
                                                              size: 24,
                                                            ),
                                                            const SizedBox(
                                                              height: 4,
                                                            ),
                                                            Text(
                                                              isCompleted
                                                                  ? _formatDuration(
                                                                      trip['cycleTime'],
                                                                    )
                                                                  : _formatDuration(
                                                                      DateTime.now()
                                                                          .difference(
                                                                            trip['wpTime'],
                                                                          ),
                                                                    ),
                                                              style: TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 10,
                                                                color:
                                                                    isCompleted
                                                                    ? Colors
                                                                          .black54
                                                                    : Colors
                                                                          .red,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .end,
                                                          children: [
                                                            const Text(
                                                              'Bongkar Port',
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                color:
                                                                    Colors.grey,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              height: 4,
                                                            ),
                                                            if (isCompleted) ...[
                                                              Text(
                                                                DateFormat(
                                                                  'HH:mm',
                                                                ).format(
                                                                  trip['portTime'],
                                                                ),
                                                                style: const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 20,
                                                                  color: Color(
                                                                    0xFF00897B,
                                                                  ),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                height: 2,
                                                              ),
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          6,
                                                                      vertical:
                                                                          2,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  color: Colors
                                                                      .grey
                                                                      .shade100,
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        4,
                                                                      ),
                                                                ),
                                                                child: Text(
                                                                  '${_numFormat.format(trip['portNetto'])} MT',
                                                                  style: const TextStyle(
                                                                    fontSize:
                                                                        11,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    color: Colors
                                                                        .black87,
                                                                  ),
                                                                ),
                                                              ),
                                                            ] else ...[
                                                              const Text(
                                                                'OTW',
                                                                style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 20,
                                                                  color: Color(
                                                                    0xFFFF9800,
                                                                  ),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                height: 2,
                                                              ),
                                                              const Text(
                                                                '- MT',
                                                                style: TextStyle(
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: Colors
                                                                      .grey,
                                                                ),
                                                              ),
                                                            ],
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          }

                                          return Card(
                                            margin: const EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              side: BorderSide(
                                                color: Colors.grey.shade200,
                                              ),
                                            ),
                                            child: Padding(
                                              padding: const EdgeInsets.all(
                                                16.0,
                                              ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          12,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: isCompleted
                                                          ? const Color(
                                                              0xFF00897B,
                                                            ).withOpacity(0.1)
                                                          : const Color(
                                                              0xFFFF9800,
                                                            ).withOpacity(0.1),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Icon(
                                                      isCompleted
                                                          ? Icons
                                                                .check_circle_rounded
                                                          : Icons
                                                                .local_shipping_rounded,
                                                      color: isCompleted
                                                          ? const Color(
                                                              0xFF00897B,
                                                            )
                                                          : const Color(
                                                              0xFFFF9800,
                                                            ),
                                                      size: 28,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  Expanded(
                                                    flex: 2,
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          trip['truckId'],
                                                          style:
                                                              const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 18,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 8,
                                                                vertical: 2,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color: Colors
                                                                .grey
                                                                .shade100,
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  4,
                                                                ),
                                                          ),
                                                          child: Text(
                                                            trip['transporter'],
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: Colors
                                                                  .grey
                                                                  .shade700,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Expanded(
                                                    flex: 3,
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          'Loading WP ($tglBerangkat)',
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 11,
                                                                color:
                                                                    Colors.grey,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          height: 2,
                                                        ),
                                                        Text(
                                                          DateFormat(
                                                            'HH:mm',
                                                          ).format(
                                                            trip['wpTime'],
                                                          ),
                                                          style:
                                                              const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 16,
                                                                color: Color(
                                                                  0xFF673AB7,
                                                                ),
                                                              ),
                                                        ),
                                                        Text(
                                                          '${_numFormat.format(trip['wpNetto'])} MT',
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const Icon(
                                                    Icons.arrow_forward_rounded,
                                                    color: Colors.grey,
                                                    size: 20,
                                                  ),
                                                  const SizedBox(width: 16),
                                                  Expanded(
                                                    flex: 3,
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        const Text(
                                                          'Dumping Port',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            color: Colors.grey,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 2,
                                                        ),
                                                        if (isCompleted) ...[
                                                          Text(
                                                            DateFormat(
                                                              'HH:mm',
                                                            ).format(
                                                              trip['portTime'],
                                                            ),
                                                            style:
                                                                const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 16,
                                                                  color: Color(
                                                                    0xFF00897B,
                                                                  ),
                                                                ),
                                                          ),
                                                          Text(
                                                            '${_numFormat.format(trip['portNetto'])} MT',
                                                            style:
                                                                const TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                ),
                                                          ),
                                                        ] else ...[
                                                          const Text(
                                                            'OTW',
                                                            style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              fontSize: 16,
                                                              color: Color(
                                                                0xFFFF9800,
                                                              ),
                                                            ),
                                                          ),
                                                          const Text(
                                                            '-',
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                  Expanded(
                                                    flex: 2,
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .end,
                                                      children: [
                                                        const Text(
                                                          'Cycle Time',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            color: Colors.grey,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        if (isCompleted)
                                                          Text(
                                                            _formatDuration(
                                                              trip['cycleTime'],
                                                            ),
                                                            style:
                                                                const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 13,
                                                                ),
                                                          )
                                                        else
                                                          Text(
                                                            _formatDuration(
                                                              DateTime.now()
                                                                  .difference(
                                                                    trip['wpTime'],
                                                                  ),
                                                            ),
                                                            style:
                                                                const TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize: 13,
                                                                  color: Colors
                                                                      .red,
                                                                ),
                                                          ),
                                                      ],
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

  Widget _buildFilterDropdown(
    String label,
    String value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Color(0xFF673AB7),
          fontSize: 14,
        ),
        border: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.grey,
          ),
          items: items.map((String val) {
            return DropdownMenuItem(
              value: val,
              child: Text(
                val,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
