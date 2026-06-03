import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

class TrackingHaulingScreen extends StatefulWidget {
  const TrackingHaulingScreen({super.key});

  @override
  State<TrackingHaulingScreen> createState() => _TrackingHaulingScreenState();
}

class _TrackingHaulingScreenState extends State<TrackingHaulingScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DateTime _selectedDate = DateTime.now();
  String _selectedType = 'SEMUA';
  String _selectedTransporter = 'Semua PT';
  bool _isLoading = true;

  List<Map<String, dynamic>> _trackingData = [];
  List<String> _uniquePTs = ['Semua PT'];

  @override
  void initState() {
    super.initState();
    _fetchTrackingData();
  }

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
        _isLoading = true;
      });
      _fetchTrackingData();
    }
  }

  Future<void> _fetchTrackingData() async {
    DateTime shiftStart = _getShiftStart(_selectedDate);
    DateTime shiftEnd = shiftStart.add(const Duration(days: 1));

    try {
      // 1. Tarik Data Master Rute Dulu (Buat modal detektif)
      var routeSnap = await _db.collection('master_routes').get();
      Map<String, Map<String, dynamic>> masterRoutes = {};
      for (var r in routeSnap.docs) {
        masterRoutes[r.id] = r.data();
      }

      // 2. Tarik Data WP, Port, dan Checkpoints
      var wpSnap = await _db
          .collection('hauling_wp')
          .where('timestamp', isGreaterThanOrEqualTo: shiftStart)
          .where('timestamp', isLessThan: shiftEnd)
          .get();
      var portSnap = await _db
          .collection('hauling_port')
          .where('timestamp', isGreaterThanOrEqualTo: shiftStart)
          .where(
            'timestamp',
            isLessThan: shiftEnd.add(const Duration(hours: 12)),
          )
          .get();
      var cpSnap = await _db
          .collection('hauling_checkpoints')
          .where('timestamp', isGreaterThanOrEqualTo: shiftStart)
          .where(
            'timestamp',
            isLessThan: shiftEnd.add(const Duration(hours: 12)),
          )
          .get();

      Map<String, Map<String, dynamic>> tripsMap = {};
      Set<String> pts = {'Semua PT'};

      // A. Proses Data WP
      for (var doc in wpSnap.docs) {
        var data = doc.data();
        if (data['timestamp'] == null) continue;

        String truckId = (data['TRUCK_ID'] ?? '').toString();
        String pt = (data['TRANSPORTER'] ?? 'UNKNOWN')
            .toString()
            .toUpperCase()
            .trim();
        String rid =
            data['rid'] ??
            'WP-${truckId}-${(data['timestamp'] as Timestamp).millisecondsSinceEpoch}';

        if (pt.isNotEmpty) pts.add(pt);

        tripsMap[rid] = {
          'rid': rid,
          'truckId': truckId,
          'transporter': pt,
          'type': 'MUATAN',
          'events': [
            {
              'location': 'Washing Plant (WP)',
              'action': 'START',
              'time': (data['timestamp'] as Timestamp).toDate(),
            },
          ],
          'isAnomaly': false,
          'missingCPs': <String>[],
        };
      }

      // B. Proses Data Checkpoints
      for (var doc in cpSnap.docs) {
        var data = doc.data();
        if (data['timestamp'] == null || data['rid'] == null) continue;

        String rid = data['rid'];
        if (!tripsMap.containsKey(rid)) {
          String pt = (data['transporter'] ?? 'UNKNOWN')
              .toString()
              .toUpperCase();
          if (pt.isNotEmpty) pts.add(pt);

          tripsMap[rid] = {
            'rid': rid,
            'truckId': data['truckId'] ?? 'UNKNOWN',
            'transporter': pt,
            'type': data['type'] ?? 'UNKNOWN',
            'events': [],
            'isAnomaly': false,
            'missingCPs': <String>[],
          };
        }

        (tripsMap[rid]!['events'] as List).add({
          'location': data['checkpoint'] ?? 'POS',
          'action': data['scanType'] ?? 'SCAN',
          'time': (data['timestamp'] as Timestamp).toDate(),
        });
      }

      // C. Proses Data Port
      for (var doc in portSnap.docs) {
        var data = doc.data();
        if (data['timestamp'] == null) continue;

        String truckId = (data['TRUCK_ID'] ?? '').toString();
        String pt = (data['TRANSPORTER'] ?? 'UNKNOWN')
            .toString()
            .toUpperCase()
            .trim();
        String rid = data['rid'] ?? '';

        if (pt.isNotEmpty) pts.add(pt);

        if (rid.isNotEmpty && tripsMap.containsKey(rid)) {
          (tripsMap[rid]!['events'] as List).add({
            'location': 'Timbangan Port',
            'action': 'END',
            'time': (data['timestamp'] as Timestamp).toDate(),
          });
        }
      }

      // D. Urutkan Events dan DETEKSI ANOMALI Lapis 2
      List<Map<String, dynamic>> finalTrips = [];
      tripsMap.forEach((key, trip) {
        List<dynamic> events = trip['events'];
        events.sort(
          (a, b) => (a['time'] as DateTime).compareTo(b['time'] as DateTime),
        );

        // POKA-YOKE LAPIS 2: Cek apakah ada pos yang dilewatkan!
        String pt = trip['transporter'];
        String type = trip['type'];

        List<String> actualVisitedCPs = [];
        for (var e in events) {
          // Kita anggap dia udah ngelewatin pos kalau ada riwayat IN
          if (e['action'] == 'IN') {
            actualVisitedCPs.add(e['location']);
          }
        }

        List<dynamic> expectedRoute = [];
        if (masterRoutes.containsKey(pt)) {
          expectedRoute = type == 'MUATAN'
              ? (masterRoutes[pt]!['muatanRoute'] ?? [])
              : (masterRoutes[pt]!['kosonganRoute'] ?? []);
        }

        List<String> missingCPs = [];
        for (var expectedCP in expectedRoute) {
          if (!actualVisitedCPs.contains(expectedCP.toString())) {
            missingCPs.add(expectedCP.toString());
          }
        }

        // Kalau ada pos yang terlewat, nyalain alarm anomali!
        trip['isAnomaly'] = missingCPs.isNotEmpty;
        trip['missingCPs'] = missingCPs;

        finalTrips.add(trip);
      });

      // E. Urutkan Trips berdasarkan waktu mulai terbaru
      finalTrips.sort((a, b) {
        if ((a['events'] as List).isEmpty) return 1;
        if ((b['events'] as List).isEmpty) return -1;
        DateTime timeA = a['events'][0]['time'];
        DateTime timeB = b['events'][0]['time'];
        return timeB.compareTo(timeA);
      });

      if (mounted) {
        setState(() {
          _trackingData = finalTrips;
          _uniquePTs = pts.toList()..sort();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetch tracking: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal narik data tracking: $e')),
        );
      }
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.inMinutes < 60) return "${duration.inMinutes} Menit";
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    return "${duration.inHours} Jam $twoDigitMinutes Mnt";
  }

  Widget _buildTimeline(List<dynamic> events) {
    if (events.isEmpty)
      return const Text(
        'Belum ada data perjalanan.',
        style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
      );

    List<Widget> nodes = [];

    for (int i = 0; i < events.length; i++) {
      var currentEvent = events[i];
      DateTime currentTime = currentEvent['time'];
      String location = currentEvent['location'];
      String action = currentEvent['action'];

      bool isLast = i == events.length - 1;

      String durationText = '';
      Color durationColor = Colors.transparent;
      IconData? durationIcon;

      if (!isLast) {
        var nextEvent = events[i + 1];
        DateTime nextTime = nextEvent['time'];
        Duration diff = nextTime.difference(currentTime);

        if (action == 'IN' &&
            nextEvent['action'] == 'OUT' &&
            location == nextEvent['location']) {
          durationText = 'Waktu Tunggu/Istirahat: ${_formatDuration(diff)}';
          durationColor = diff.inMinutes > 30 ? Colors.red : Colors.orange;
          durationIcon = Icons.coffee_rounded;
        } else if (action == 'OUT' || action == 'START') {
          durationText = 'Waktu Jalan: ${_formatDuration(diff)}';
          durationColor = Colors.blue;
          durationIcon = Icons.directions_car_filled_rounded;
        }
      }

      Color nodeColor = Colors.grey;
      if (action == 'START' || action == 'END')
        nodeColor = const Color(0xFF673AB7);
      if (action == 'IN') nodeColor = Colors.green;
      if (action == 'OUT') nodeColor = Colors.orange;

      nodes.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: nodeColor.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.circle, size: 12, color: nodeColor),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: durationText.isNotEmpty ? 40 : 20,
                    color: Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        DateFormat('HH:mm').format(currentTime),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: nodeColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          action,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: nodeColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          location,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (durationText.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(durationIcon, size: 14, color: durationColor),
                        const SizedBox(width: 4),
                        Text(
                          durationText,
                          style: TextStyle(
                            fontSize: 12,
                            color: durationColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ] else ...[
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(children: nodes);
  }

  Widget _buildShimmerLoading() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: 3,
      itemBuilder: (context, index) => Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Container(
          height: 200,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isToday =
        _getShiftStart(_selectedDate) == _getShiftStart(DateTime.now());

    List<Map<String, dynamic>> displayedTrips = _trackingData;
    if (_selectedType != 'SEMUA') {
      displayedTrips = displayedTrips
          .where((t) => t['type'] == _selectedType)
          .toList();
    }
    if (_selectedTransporter != 'Semua PT') {
      displayedTrips = displayedTrips
          .where((t) => t['transporter'] == _selectedTransporter)
          .toList();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Dashboard Tracking Hauling',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() => _isLoading = true);
              _fetchTrackingData();
            },
            tooltip: 'Refresh Data',
          ),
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
                DateFormat('dd MMM yyyy').format(_getShiftStart(_selectedDate)),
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
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedType,
                        decoration: const InputDecoration(
                          labelText: 'Tipe Perjalanan',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        items: ['SEMUA', 'MUATAN', 'KOSONGAN']
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _selectedType = val!),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      color: Colors.grey.shade300,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _uniquePTs.contains(_selectedTransporter)
                            ? _selectedTransporter
                            : 'Semua PT',
                        decoration: const InputDecoration(
                          labelText: 'Transporter (PT)',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        isExpanded: true,
                        items: _uniquePTs
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _selectedTransporter = val!),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: _isLoading
                    ? _buildShimmerLoading()
                    : displayedTrips.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.satellite_alt_rounded,
                              size: 80,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isToday
                                  ? 'Belum ada pergerakan truk yang terdeteksi hari ini.'
                                  : 'Tidak ada data tracking untuk tanggal ini.',
                              style: TextStyle(color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        physics: const BouncingScrollPhysics(),
                        itemCount: displayedTrips.length,
                        itemBuilder: (context, index) {
                          var trip = displayedTrips[index];
                          bool isMuatan = trip['type'] == 'MUATAN';

                          // CEK STATUS ANOMALI DARI LAPIS 2
                          bool isAnomaly = trip['isAnomaly'] ?? false;
                          List<String> missingCPs = trip['missingCPs'] ?? [];

                          return Card(
                            elevation: 3,
                            margin: const EdgeInsets.only(bottom: 20),
                            shadowColor: Colors.black12,
                            // Kalau Anomali, border kartunya langsung merah menyala!
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: isAnomaly
                                  ? const BorderSide(
                                      color: Colors.red,
                                      width: 2,
                                    )
                                  : BorderSide.none,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // HEADER KARTU
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: isMuatan
                                                  ? Colors.orange.withOpacity(
                                                      0.1,
                                                    )
                                                  : Colors.green.withOpacity(
                                                      0.1,
                                                    ),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              Icons.local_shipping_rounded,
                                              color: isMuatan
                                                  ? Colors.orange
                                                  : Colors.green,
                                              size: 24,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                trip['truckId'],
                                                style: const TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                trip['transporter'],
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isMuatan
                                              ? Colors.orange
                                              : Colors.green,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          trip['type'],
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 10,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'ID: ${trip['rid']}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade400,
                                      fontFamily: 'monospace',
                                    ),
                                  ),

                                  // ==========================================================
                                  // BANNER PERINGATAN ANOMALI (MUNCUL KALO ADA POS BOLONG)
                                  // ==========================================================
                                  if (isAnomaly) ...[
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade50,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.red.shade200,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.warning_amber_rounded,
                                            color: Colors.red,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  '⚠️ ANOMALI PERJALANAN!',
                                                  style: TextStyle(
                                                    color: Colors.red,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                Text(
                                                  'Truk tidak melakukan scan masuk di pos: ${missingCPs.join(", ")}',
                                                  style: const TextStyle(
                                                    color: Colors.red,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],

                                  // ==========================================================
                                  const Divider(height: 30, thickness: 1),

                                  // TIMELINE BODY
                                  _buildTimeline(trip['events']),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
