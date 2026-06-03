import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:async';

class PerformanceDashboardScreen extends StatefulWidget {
  const PerformanceDashboardScreen({super.key});

  @override
  State<PerformanceDashboardScreen> createState() =>
      _PerformanceDashboardScreenState();
}

class _PerformanceDashboardScreenState
    extends State<PerformanceDashboardScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final NumberFormat _numFormat = NumberFormat('#,##0.00', 'id_ID');
  final NumberFormat _ritaseFormat = NumberFormat('#,##0', 'id_ID');
  final NumberFormat _percentFormat = NumberFormat('#,##0.0', 'id_ID');

  bool _isLiveMode = true;
  DateTime? _customSelectedDate;
  Timer? _liveTimer;

  // 🛡️ ANTI-VAMPIR: Simpan Stream di sini biar gak di-rebuild terus sama timer!
  Stream<QuerySnapshot>? _wpStream;
  Stream<QuerySnapshot>? _portStream;

  @override
  void initState() {
    super.initState();
    // 🛡️ Bikin jalurnya sekali aja pas halaman dibuka
    _setupStreams();

    _liveTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (_isLiveMode && mounted) {
        setState(() {}); // Sekarang aman! Gak akan narik data ulang!
      }
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }

  // 🛡️ ANTI-VAMPIR: Fungsi sakti buat batesin tarikan data dari Firestore
  void _setupStreams() {
    DateTime currentShift = _isLiveMode
        ? _getShiftStart(DateTime.now())
        : DateTime(
            _customSelectedDate!.year,
            _customSelectedDate!.month,
            _customSelectedDate!.day,
            6,
            0,
            0,
          );

    // Kita cuma butuh data 3 shift ke belakang buat grafik Trend!
    DateTime startDate = currentShift.subtract(const Duration(days: 2));
    DateTime endDate = currentShift.add(const Duration(days: 1));

    _wpStream = _db
        .collection('hauling_wp')
        .where('timestamp', isGreaterThanOrEqualTo: startDate)
        .where('timestamp', isLessThan: endDate)
        .snapshots();

    _portStream = _db
        .collection('hauling_port')
        .where('timestamp', isGreaterThanOrEqualTo: startDate)
        .where('timestamp', isLessThan: endDate)
        .snapshots();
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
    DateTime initial = _isLiveMode
        ? _getShiftStart(DateTime.now())
        : _customSelectedDate!;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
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

    if (picked != null) {
      DateTime todayShift = _getShiftStart(DateTime.now());
      DateTime pickedShift = DateTime(
        picked.year,
        picked.month,
        picked.day,
        6,
        0,
        0,
      );

      setState(() {
        if (pickedShift.isAtSameMomentAs(todayShift)) {
          _isLiveMode = true;
          _customSelectedDate = null;
        } else {
          _isLiveMode = false;
          _customSelectedDate = picked;
        }
        // 🛡️ Kalau tanggal diubah user, jalurnya kita reset sesuai tanggalnya
        _setupStreams();
      });
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    return "${duration.inHours} Jam $twoDigitMinutes Mnt";
  }

  String _formatMinutesToText(int totalMinutes) {
    int hours = totalMinutes ~/ 60;
    int mins = totalMinutes % 60;
    if (hours == 0 && mins == 0) return "Menghitung...";
    return "$hours Jam $mins Mnt";
  }

  Widget _buildKPICard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String badgeText,
    Color? bgColor,
    Color? valueColor,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border(bottom: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: valueColor ?? const Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: bgColor != null ? Colors.white70 : Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: bgColor != null ? Colors.white : color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendChart(
    List<double> wpTonase,
    List<int> wpRitase,
    List<double> portTonase,
    List<int> portRitase,
    List<DateTime> shiftDates,
  ) {
    double maxY = [...wpTonase, ...portTonase].reduce((a, b) => a > b ? a : b);
    maxY = maxY + (maxY * 0.2);
    if (maxY == 0) maxY = 100;

    List<BarChartGroupData> barGroups = [];
    for (int i = 0; i < 3; i++) {
      barGroups.add(
        BarChartGroupData(
          x: i,
          barsSpace: 12,
          barRods: [
            BarChartRodData(
              toY: wpTonase[i],
              color: const Color(0xFF673AB7),
              width: 16,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(4),
              ),
            ),
            BarChartRodData(
              toY: portTonase[i],
              color: const Color(0xFF00897B),
              width: 16,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(4),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 300,
      padding: const EdgeInsets.all(16),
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Trend (3 Shift)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF673AB7),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'WP',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF00897B),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Port',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 30),
          Expanded(
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Colors.grey.shade200, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 35,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const Text('');
                        return Text(
                          '${(value / 1000).toStringAsFixed(0)}k',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index >= 0 && index < shiftDates.length) {
                          String dateStr = DateFormat(
                            'dd MMM',
                          ).format(shiftDates[index]);
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              dateStr,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  handleBuiltInTouches: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) =>
                        Colors.blueGrey.shade900.withOpacity(0.95),
                    tooltipPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      String label = rodIndex == 0 ? 'WP' : 'Port';
                      int ritase = rodIndex == 0
                          ? wpRitase[groupIndex]
                          : portRitase[groupIndex];
                      return BarTooltipItem(
                        '$label\n',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        children: [
                          TextSpan(
                            text: '${_numFormat.format(rod.toY)} MT\n',
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                          TextSpan(
                            text: '${_ritaseFormat.format(ritase)} Truk',
                            style: const TextStyle(
                              color: Colors.lightBlueAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                              height: 1.5,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                barGroups: barGroups,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveTrucksTable(
    List<Map<String, dynamic>> activeTrucks,
    DateTime referenceTime,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Radar Truk (OTW)',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${activeTrucks.length} Unit Aktif',
                  style: const TextStyle(
                    color: Color(0xFFE53935),
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (activeTrucks.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  'Semua truk sudah sampai di Port! 🎉',
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: activeTrucks.length,
              separatorBuilder: (context, index) =>
                  Divider(color: Colors.grey.shade200),
              itemBuilder: (context, index) {
                var truck = activeTrucks[index];
                Duration duration = referenceTime.difference(
                  truck['waktu_berangkat'],
                );
                if (duration.isNegative) duration = const Duration(minutes: 0);

                Color statusColor = Colors.green;
                if (duration.inHours >= 4 && duration.inHours < 8) {
                  statusColor = Colors.orange;
                } else if (duration.inHours >= 8) {
                  statusColor = Colors.red;
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.local_shipping,
                          color: Color(0xFF333333),
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              truck['plat_nomor'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Container(
                              margin: const EdgeInsets.only(top: 2, bottom: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blueGrey.shade50,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                truck['transporter'],
                                style: TextStyle(
                                  fontSize: 9,
                                  color: Colors.blueGrey.shade700,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              'Berangkat: ${DateFormat('dd MMM, HH:mm').format(truck['waktu_berangkat'])}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatDuration(duration),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: statusColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'OTW',
                            style: TextStyle(
                              fontSize: 10,
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildLeaderboard(Map<String, double> leaderboardData) {
    var sortedTransporters = leaderboardData.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    double maxTonase = sortedTransporters.isNotEmpty
        ? sortedTransporters.first.value
        : 100;

    return Container(
      padding: const EdgeInsets.all(16),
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.emoji_events, color: Color(0xFFFFB300), size: 20),
              SizedBox(width: 8),
              Text(
                'MVP Transporter',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (sortedTransporters.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  'Belum ada muatan.',
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sortedTransporters.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                String name = sortedTransporters[index].key;
                double tonase = sortedTransporters[index].value;
                double progress = tonase / maxTonase;

                String rankMedal = '🏅';
                Color barColor = Colors.blueGrey;
                if (index == 0) {
                  rankMedal = '🥇';
                  barColor = const Color(0xFFFFB300);
                } else if (index == 1) {
                  rankMedal = '🥈';
                  barColor = const Color(0xFF9E9E9E);
                } else if (index == 2) {
                  rankMedal = '🥉';
                  barColor = const Color(0xFFD84315);
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(rankMedal, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${_numFormat.format(tonase)} MT',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Color(0xFF673AB7),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: Colors.grey.shade200,
                        color: barColor,
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    DateTime now = DateTime.now();

    DateTime currentShift = _isLiveMode
        ? _getShiftStart(now)
        : DateTime(
            _customSelectedDate!.year,
            _customSelectedDate!.month,
            _customSelectedDate!.day,
            6,
            0,
            0,
          );

    DateTime shiftEnd = currentShift.add(const Duration(days: 1));
    DateTime referenceTime = _isLiveMode ? now : shiftEnd;
    String badgeLabel = _isLiveMode ? 'Live' : 'Histori';

    List<DateTime> shiftDates = [];
    for (int i = 2; i >= 0; i--) {
      shiftDates.add(currentShift.subtract(Duration(days: i)));
    }

    double screenWidth = MediaQuery.of(context).size.width;
    bool isMobile = screenWidth < 800;

    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Performance Dashboard',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          if (!_isLiveMode)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton.icon(
                onPressed: () => setState(() {
                  _isLiveMode = true;
                  _customSelectedDate = null;
                  _setupStreams(); // 🛡️ Balik ke live, reset jalurnya
                }),
                icon: const Icon(
                  Icons.history_toggle_off_rounded,
                  color: Colors.orangeAccent,
                  size: 18,
                ),
                label: const Text(
                  'Kembali ke Live',
                  style: TextStyle(
                    color: Colors.orangeAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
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
                DateFormat('dd MMM yyyy').format(currentShift),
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
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: EdgeInsets.all(isMobile ? 16.0 : 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isLiveMode
                        ? 'Live Command Center'
                        : 'Historical Data Center',
                    style: TextStyle(
                      fontSize: isMobile ? 18 : 22,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isLiveMode
                        ? 'Update Live: ${DateFormat('dd MMM yyyy, HH:mm').format(now)}'
                        : 'Data Shift: ${DateFormat('dd MMMM yyyy').format(currentShift)}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),

                  // 🛡️ ANTI-VAMPIR: Disini kita pake jalur (_wpStream) yang udah di-cache!
                  StreamBuilder<QuerySnapshot>(
                    stream: _wpStream,
                    builder: (context, snapshotWP) {
                      return StreamBuilder<QuerySnapshot>(
                        stream: _portStream, // 🛡️ Pake yang udah di-cache juga
                        builder: (context, snapshotPort) {
                          if (snapshotWP.connectionState ==
                                  ConnectionState.waiting ||
                              snapshotPort.connectionState ==
                                  ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          List<double> wpTonase = List.filled(3, 0.0);
                          List<int> wpRitase = List.filled(3, 0);
                          List<double> portTonase = List.filled(3, 0.0);
                          List<int> portRitase = List.filled(3, 0);

                          double totalTonaseWP = 0;
                          int ritaseWPTotal = 0;
                          Map<String, double> leaderboardData = {};

                          Map<String, Map<String, dynamic>> allLatestWpInfo =
                              {};
                          Map<String, DateTime> allLatestPortTimes = {};

                          // 1. Kumpulin data WP
                          for (var doc in snapshotWP.data?.docs ?? []) {
                            var data = doc.data() as Map<String, dynamic>;
                            if (data['timestamp'] == null) continue;
                            DateTime wpTime = (data['timestamp'] as Timestamp)
                                .toDate();

                            if (wpTime.isBefore(shiftEnd)) {
                              String truckNo = (data['TRUCK_ID'] ?? '')
                                  .toString();
                              String transporter =
                                  (data['TRANSPORTER'] ?? 'UNKNOWN')
                                      .toString()
                                      .toUpperCase();

                              if (!allLatestWpInfo.containsKey(truckNo) ||
                                  wpTime.isAfter(
                                    allLatestWpInfo[truckNo]!['time'],
                                  )) {
                                allLatestWpInfo[truckNo] = {
                                  'time': wpTime,
                                  'transporter': transporter,
                                };
                              }

                              DateTime wpShift = _getShiftStart(wpTime);
                              if (wpShift == currentShift) {
                                totalTonaseWP +=
                                    (data['NETTO_KG'] ?? 0).toDouble() / 1000.0;
                                ritaseWPTotal++;
                                leaderboardData[transporter] =
                                    (leaderboardData[transporter] ?? 0) +
                                    ((data['NETTO_KG'] ?? 0).toDouble() /
                                        1000.0);
                              }

                              int dayIndex = shiftDates.indexOf(wpShift);
                              if (dayIndex != -1) {
                                wpTonase[dayIndex] +=
                                    (data['NETTO_KG'] ?? 0).toDouble() / 1000.0;
                                wpRitase[dayIndex] += 1;
                              }
                            }
                          }

                          Map<String, List<DateTime>> wpHistory = {};
                          allLatestWpInfo.forEach((truckNo, info) {
                            if (!wpHistory.containsKey(truckNo)) {
                              wpHistory[truckNo] = [];
                            }
                            wpHistory[truckNo]!.add(info['time']);
                          });

                          double totalTonasePort = 0;
                          int ritasePortTotal = 0;
                          List<Duration> currentShiftCycleTimes = [];

                          // 2. Kumpulin data Port
                          for (var doc in snapshotPort.data?.docs ?? []) {
                            var data = doc.data() as Map<String, dynamic>;
                            if (data['timestamp'] == null) continue;
                            DateTime portTime = (data['timestamp'] as Timestamp)
                                .toDate();

                            if (portTime.isBefore(shiftEnd)) {
                              String truckNo = (data['TRUCK_ID'] ?? '')
                                  .toString();

                              if (!allLatestPortTimes.containsKey(truckNo) ||
                                  portTime.isAfter(
                                    allLatestPortTimes[truckNo]!,
                                  )) {
                                allLatestPortTimes[truckNo] = portTime;
                              }

                              DateTime portShift = _getShiftStart(portTime);
                              if (portShift == currentShift) {
                                totalTonasePort +=
                                    (data['NETTO_KG'] ?? 0).toDouble() / 1000.0;
                                ritasePortTotal++;

                                if (wpHistory.containsKey(truckNo)) {
                                  DateTime? lastWpBeforePort;
                                  for (var wpTime in wpHistory[truckNo]!) {
                                    if (wpTime.isBefore(portTime)) {
                                      lastWpBeforePort = wpTime;
                                    }
                                  }
                                  if (lastWpBeforePort != null) {
                                    Duration diff = portTime.difference(
                                      lastWpBeforePort,
                                    );
                                    if (diff.inMinutes > 10 &&
                                        diff.inHours < 24) {
                                      currentShiftCycleTimes.add(diff);
                                    }
                                  }
                                }
                              }

                              int dayIndex = shiftDates.indexOf(portShift);
                              if (dayIndex != -1) {
                                portTonase[dayIndex] +=
                                    (data['NETTO_KG'] ?? 0).toDouble() / 1000.0;
                                portRitase[dayIndex] += 1;
                              }
                            }
                          }

                          int avgCycleMinutes = 0;
                          if (currentShiftCycleTimes.isNotEmpty) {
                            int totalMins = currentShiftCycleTimes.fold(
                              0,
                              (sum, d) => sum + d.inMinutes,
                            );
                            avgCycleMinutes =
                                totalMins ~/ currentShiftCycleTimes.length;
                          }

                          Color cycleBgColor = const Color(0xFF4CAF50);
                          String cycleStatus = 'Kecepatan Optimal';
                          IconData cycleIcon = Icons.speed_rounded;

                          if (avgCycleMinutes > 180 && avgCycleMinutes <= 300) {
                            cycleBgColor = const Color(0xFFFF9800);
                            cycleStatus = 'Lalu Lintas Padat';
                            cycleIcon = Icons.traffic_rounded;
                          } else if (avgCycleMinutes > 300) {
                            cycleBgColor = const Color(0xFFF44336);
                            cycleStatus = 'Waktu Tempuh Kritis';
                            cycleIcon = Icons.timer_off_rounded;
                          }

                          // 3. Tarik kesimpulan aktif
                          List<Map<String, dynamic>> listTrukAktif = [];
                          int activeTrips = 0;

                          allLatestWpInfo.forEach((truckNo, info) {
                            DateTime wpTime = info['time'];
                            if (!allLatestPortTimes.containsKey(truckNo) ||
                                wpTime.isAfter(allLatestPortTimes[truckNo]!)) {
                              activeTrips++;
                              listTrukAktif.add({
                                'plat_nomor': truckNo,
                                'waktu_berangkat': wpTime,
                                'transporter': info['transporter'],
                              });
                            }
                          });

                          listTrukAktif.sort((a, b) {
                            int ptCompare = a['transporter'].compareTo(
                              b['transporter'],
                            );
                            if (ptCompare != 0) return ptCompare;
                            return a['waktu_berangkat'].compareTo(
                              b['waktu_berangkat'],
                            );
                          });

                          double susutMT = 0.0;
                          double persenSusut = 0.0;

                          // 🚀 LOGIKA BARU: Hitung Susut HANYA untuk trip yang sudah SELESAI
                          double wpCompletedTonase = 0.0;
                          double portCompletedTonase = 0.0;

                          var portDocs = snapshotPort.data?.docs.toList() ?? [];
                          // Urutkan Port dari yang terlama ke terbaru
                          portDocs.sort(
                            (a, b) => (a['timestamp'] as Timestamp).compareTo(
                              b['timestamp'],
                            ),
                          );

                          for (var wpDoc in snapshotWP.data?.docs ?? []) {
                            var wpData = wpDoc.data() as Map<String, dynamic>;
                            if (wpData['timestamp'] == null) continue;

                            DateTime wpTime = (wpData['timestamp'] as Timestamp)
                                .toDate();
                            DateTime wpShift = _getShiftStart(wpTime);

                            // Cuma proses data di shift yang lagi dipilih
                            if (wpShift == currentShift &&
                                wpTime.isBefore(shiftEnd)) {
                              String truckId = (wpData['TRUCK_ID'] ?? '')
                                  .toString();
                              double wpNetto =
                                  (wpData['NETTO_KG'] ?? 0).toDouble() / 1000.0;

                              // Cari tiket Port pasangannya (yang waktunya setelah WP ini)
                              var matchingPort = portDocs.where((p) {
                                var pData = p.data() as Map<String, dynamic>;
                                if (pData['timestamp'] == null ||
                                    pData['TRUCK_ID'].toString() != truckId)
                                  return false;
                                DateTime pTime =
                                    (pData['timestamp'] as Timestamp).toDate();
                                return pTime.isAfter(wpTime);
                              }).toList();

                              // Kalau ketemu pasangannya (Truk UDAH SAMPAI)
                              if (matchingPort.isNotEmpty) {
                                var pData =
                                    matchingPort.first.data()
                                        as Map<String, dynamic>;
                                double portNetto =
                                    (pData['NETTO_KG'] ?? 0).toDouble() /
                                    1000.0;

                                wpCompletedTonase += wpNetto;
                                portCompletedTonase += portNetto;
                              }
                            }
                          }

                          // Eksekusi hitung susut pake data yang udah matched aja!
                          if (wpCompletedTonase > 0 &&
                              portCompletedTonase > 0 &&
                              wpCompletedTonase >= portCompletedTonase) {
                            susutMT = wpCompletedTonase - portCompletedTonase;
                            persenSusut = (susutMT / wpCompletedTonase) * 100;
                          }

                          Color susutColor = Colors.white;
                          Color susutBgColor = const Color(0xFF00C853);
                          IconData susutIcon = Icons.verified_user_rounded;
                          String susutStatus = 'Susut Normal';

                          if (persenSusut > 2.0 && persenSusut <= 5.0) {
                            susutBgColor = const Color(0xFFFFB300);
                            susutIcon = Icons.warning_amber_rounded;
                            susutStatus = 'Perlu Pantauan';
                          } else if (persenSusut > 5.0) {
                            susutBgColor = const Color(0xFFD50000);
                            susutIcon = Icons.add_alert_rounded;
                            susutStatus = 'INDIKASI KENCING!';
                          }

                          return Column(
                            children: [
                              if (isMobile) ...[
                                _buildKPICard(
                                  title: 'Loading WP',
                                  value:
                                      '${_numFormat.format(totalTonaseWP)} MT',
                                  subtitle:
                                      '${_numFormat.format(ritaseWPTotal)} Ritase',
                                  icon: Icons.precision_manufacturing_rounded,
                                  color: const Color(0xFF673AB7),
                                  badgeText: badgeLabel,
                                ),
                                _buildKPICard(
                                  title: 'Dumping Port',
                                  value:
                                      '${_numFormat.format(totalTonasePort)} MT',
                                  subtitle:
                                      '${_numFormat.format(ritasePortTotal)} Ritase',
                                  icon: Icons.directions_boat_rounded,
                                  color: const Color(0xFF00897B),
                                  badgeText: badgeLabel,
                                ),
                                _buildKPICard(
                                  title: 'Ritase Aktif',
                                  value: '$activeTrips Unit',
                                  subtitle: 'Truk Menuju Port',
                                  icon: Icons.local_shipping_rounded,
                                  color: const Color(0xFFE53935),
                                  badgeText: badgeLabel,
                                ),
                                _buildKPICard(
                                  title: susutStatus,
                                  value:
                                      '${_percentFormat.format(persenSusut)} %',
                                  subtitle:
                                      'Susut ${_numFormat.format(susutMT)} MT',
                                  icon: susutIcon,
                                  color: susutColor,
                                  bgColor: susutBgColor,
                                  valueColor: Colors.white,
                                  badgeText: badgeLabel,
                                ),
                                _buildKPICard(
                                  title: cycleStatus,
                                  value: _formatMinutesToText(avgCycleMinutes),
                                  subtitle: 'Rata-rata Tempuh Shift Ini',
                                  icon: cycleIcon,
                                  color: Colors.white,
                                  bgColor: cycleBgColor,
                                  valueColor: Colors.white,
                                  badgeText: badgeLabel,
                                ),
                              ] else ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildKPICard(
                                        title: 'Loading WP',
                                        value:
                                            '${_numFormat.format(totalTonaseWP)} MT',
                                        subtitle:
                                            '${_numFormat.format(ritaseWPTotal)} Ritase',
                                        icon: Icons
                                            .precision_manufacturing_rounded,
                                        color: const Color(0xFF673AB7),
                                        badgeText: badgeLabel,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildKPICard(
                                        title: 'Dumping Port',
                                        value:
                                            '${_numFormat.format(totalTonasePort)} MT',
                                        subtitle:
                                            '${_numFormat.format(ritasePortTotal)} Ritase',
                                        icon: Icons.directions_boat_rounded,
                                        color: const Color(0xFF00897B),
                                        badgeText: badgeLabel,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildKPICard(
                                        title: 'Ritase Aktif',
                                        value: '$activeTrips Unit',
                                        subtitle: 'Truk Menuju Port',
                                        icon: Icons.local_shipping_rounded,
                                        color: const Color(0xFFE53935),
                                        badgeText: badgeLabel,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildKPICard(
                                        title: susutStatus,
                                        value:
                                            '${_percentFormat.format(persenSusut)} %',
                                        subtitle:
                                            'Susut ${_numFormat.format(susutMT)} MT',
                                        icon: susutIcon,
                                        color: susutColor,
                                        bgColor: susutBgColor,
                                        valueColor: Colors.white,
                                        badgeText: badgeLabel,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildKPICard(
                                        title: cycleStatus,
                                        value: _formatMinutesToText(
                                          avgCycleMinutes,
                                        ),
                                        subtitle: 'Rata-rata Tempuh Shift Ini',
                                        icon: cycleIcon,
                                        color: Colors.white,
                                        bgColor: cycleBgColor,
                                        valueColor: Colors.white,
                                        badgeText: badgeLabel,
                                      ),
                                    ),
                                  ],
                                ),
                              ],

                              const SizedBox(height: 20),
                              _buildTrendChart(
                                wpTonase,
                                wpRitase,
                                portTonase,
                                portRitase,
                                shiftDates,
                              ),
                              const SizedBox(height: 20),

                              if (isMobile) ...[
                                _buildActiveTrucksTable(
                                  listTrukAktif,
                                  referenceTime,
                                ),
                                const SizedBox(height: 16),
                                _buildLeaderboard(leaderboardData),
                              ] else ...[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: _buildActiveTrucksTable(
                                        listTrukAktif,
                                        referenceTime,
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      flex: 4,
                                      child: _buildLeaderboard(leaderboardData),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
