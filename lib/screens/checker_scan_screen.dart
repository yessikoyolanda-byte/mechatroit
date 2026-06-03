import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

class CheckerScanScreen extends StatefulWidget {
  const CheckerScanScreen({super.key});

  @override
  State<CheckerScanScreen> createState() => _CheckerScanScreenState();
}

class _CheckerScanScreenState extends State<CheckerScanScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String _userName = 'Checker';
  String _selectedCheckpoint = 'MONTOM';
  bool _isProcessing = false;

  final List<String> _checkpointList = ['MONTOM', 'KM66', 'LATAP'];

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _preloadMasterRoutesUntukOffline();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _userName = prefs.getString('logged_in_user_name') ?? 'Checker';
      });
    }
  }

  Future<void> _preloadMasterRoutesUntukOffline() async {
    try {
      await _db
          .collection('master_routes')
          .get(const GetOptions(source: Source.serverAndCache));
      debugPrint(
        "✅ CACHE OFFLINE READY: Master Rute berhasil disedot ke memori HP!",
      );
    } catch (e) {
      debugPrint("⚠️ CACHE OFFLINE GAGAL: $e");
    }
  }

  // ======================================================================
  // ALGORITMA SAKTI: FAST QUERY (Anti Loading Lama pas Sinyal Palsu)
  // ======================================================================
  Future<QuerySnapshot> _fastQueryGet(Query query) async {
    try {
      // Kasih waktu cuma 2 DETIK buat nembak server.
      return await query.get().timeout(const Duration(seconds: 2));
    } catch (e) {
      // Kalau 2 detik ga ada balasan (Sinyal Palsu), BANTING SETIR ke Cache Lokal HP!
      debugPrint("Sinyal lemot! Banting setir ke Cache Lokal...");
      return await query.get(const GetOptions(source: Source.cache));
    }
  }

  Future<void> _scanQRCode(String scanType) async {
    String? res = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SimpleBarcodeScannerPage()),
    );

    if (res != null && res.isNotEmpty && res != '-1') {
      setState(() => _isProcessing = true);

      try {
        Map<String, dynamic> qrData = jsonDecode(res);

        if (!qrData.containsKey('rid') || !qrData.containsKey('tk')) {
          throw Exception(
            "Format QR Code tidak valid atau bukan cetakan sistem kita.",
          );
        }

        String rid = qrData['rid'];
        String transporter = (qrData['pt'] ?? 'UNKNOWN')
            .toString()
            .toUpperCase()
            .trim();
        String tripType = (qrData['ty'] ?? 'MUATAN')
            .toString()
            .toUpperCase()
            .trim();

        // CEK MASTER RUTE PAKE LOGIKA ANTI-LEMOT
        DocumentSnapshot masterDoc;
        try {
          masterDoc = await _db
              .collection('master_routes')
              .doc(transporter)
              .get(const GetOptions(source: Source.cache));
          if (!masterDoc.exists) {
            masterDoc = await _db
                .collection('master_routes')
                .doc(transporter)
                .get(const GetOptions(source: Source.server))
                .timeout(const Duration(seconds: 3));
          }
        } catch (e) {
          masterDoc = await _db
              .collection('master_routes')
              .doc(transporter)
              .get(const GetOptions(source: Source.cache));
        }

        if (!masterDoc.exists) {
          throw Exception(
            "Truk Ditolak!\nPerusahaan $transporter belum dikonfigurasi di Master Rute oleh Admin. (Pastikan Anda sudah online sekali untuk sinkronisasi awal).",
          );
        }

        var routeData = masterDoc.data() as Map<String, dynamic>;
        List<dynamic> allowedRoute = tripType == 'MUATAN'
            ? (routeData['muatanRoute'] ?? [])
            : (routeData['kosonganRoute'] ?? []);

        if (!allowedRoute.contains(_selectedCheckpoint)) {
          throw Exception(
            "TRUK NYASAR!\n$transporter TIDAK PUNYA IZIN lewat pos $_selectedCheckpoint untuk jalur $tripType.",
          );
        }

        // POKA-YOKE LAPIS 1 PAKE FUNGSI FAST QUERY
        if (scanType == 'OUT') {
          var inScanCheck = await _fastQueryGet(
            _db
                .collection('hauling_checkpoints')
                .where('rid', isEqualTo: rid)
                .where('checkpoint', isEqualTo: _selectedCheckpoint)
                .where('scanType', isEqualTo: 'IN'),
          );

          if (inScanCheck.docs.isEmpty) {
            throw Exception(
              "PINTU DIBLOKIR! 🛑\nTruk ini BELUM di-scan MASUK di pos $_selectedCheckpoint. Silakan scan TRUK MASUK terlebih dahulu!",
            );
          }

          var outScanCheck = await _fastQueryGet(
            _db
                .collection('hauling_checkpoints')
                .where('rid', isEqualTo: rid)
                .where('checkpoint', isEqualTo: _selectedCheckpoint)
                .where('scanType', isEqualTo: 'OUT'),
          );

          if (outScanCheck.docs.isNotEmpty) {
            throw Exception(
              "SUDAH KELUAR! ⚠️\nTruk ini sudah di-scan KELUAR sebelumnya di pos ini.",
            );
          }
        } else if (scanType == 'IN') {
          var duplicateInCheck = await _fastQueryGet(
            _db
                .collection('hauling_checkpoints')
                .where('rid', isEqualTo: rid)
                .where('checkpoint', isEqualTo: _selectedCheckpoint)
                .where('scanType', isEqualTo: 'IN'),
          );

          if (duplicateInCheck.docs.isNotEmpty) {
            throw Exception(
              "SUDAH TERCATAT! ⚠️\nTruk ini sudah di-scan MASUK sebelumnya di pos ini.",
            );
          }
        }

        // Nulis ke Firebase (Ini udah otomatis lari ke memori lokal kalau ga ada sinyal)
        await _db.collection('hauling_checkpoints').add({
          'rid': rid,
          'truckId': qrData['tk'],
          'transporter': transporter,
          'type': tripType,
          'checkpoint': _selectedCheckpoint,
          'scanType': scanType,
          'timestamp': FieldValue.serverTimestamp(),
          'scannedBy': _userName,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✅ SUKSES! Truk ${qrData['tk']} ($scanType) berhasil dicatat.',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } catch (e) {
        String errorMessage = e.toString();
        if (errorMessage.contains("Exception: ")) {
          errorMessage = errorMessage.replaceAll("Exception: ", "");
        } else {
          errorMessage = "GAGAL! Terjadi kesalahan teknis. Pastikan QR valid.";
        }

        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: const [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red,
                    size: 32,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'AKSES DITOLAK',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              content: Text(
                errorMessage,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'TUTUP',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  DateTime _getTodayStart() {
    DateTime now = DateTime.now();
    if (now.hour >= 6) {
      return DateTime(now.year, now.month, now.day, 6, 0, 0);
    } else {
      DateTime yesterday = now.subtract(const Duration(days: 1));
      return DateTime(yesterday.year, yesterday.month, yesterday.day, 6, 0, 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Mode Checker Jaga',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF00897B),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (mounted) Navigator.pushReplacementNamed(context, '/');
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF00897B),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, $_userName!',
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 8),
                const Text(
                  'LOKASI POS JAGA:',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCheckpoint,
                      isExpanded: true,
                      icon: const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF00897B),
                      ),
                      items: _checkpointList.map((String val) {
                        return DropdownMenuItem(
                          value: val,
                          child: Text(
                            val,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Color(0xFF333333),
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null)
                          setState(() => _selectedCheckpoint = val);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _isProcessing ? null : () => _scanQRCode('IN'),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      height: 140,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.green.withOpacity(0.4),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _isProcessing
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Icon(
                                  Icons.login_rounded,
                                  size: 50,
                                  color: Colors.white,
                                ),
                          const SizedBox(height: 12),
                          const Text(
                            'TRUK MASUK\n(SCAN IN)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: InkWell(
                    onTap: _isProcessing ? null : () => _scanQRCode('OUT'),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      height: 140,
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.4),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _isProcessing
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Icon(
                                  Icons.logout_rounded,
                                  size: 50,
                                  color: Colors.white,
                                ),
                          const SizedBox(height: 12),
                          const Text(
                            'TRUK KELUAR\n(SCAN OUT)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),
          const Divider(thickness: 1),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Riwayat Scan Shift Ini:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.black54,
                ),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection('hauling_checkpoints')
                  .where('scannedBy', isEqualTo: _userName)
                  .where('timestamp', isGreaterThanOrEqualTo: _getTodayStart())
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'Belum ada truk yang di-scan shift ini.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var data =
                        snapshot.data!.docs[index].data()
                            as Map<String, dynamic>;
                    bool isScanIn = data['scanType'] == 'IN';

                    // Kalau offline, FieldValue.serverTimestamp() ngereturn null sblm masuk server.
                    // Jadi kita pake Datetime.now() sementara di layar biar ga error
                    DateTime time =
                        (data['timestamp'] as Timestamp?)?.toDate() ??
                        DateTime.now();

                    return Card(
                      elevation: 1,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isScanIn
                              ? Colors.green.withOpacity(0.1)
                              : Colors.orange.withOpacity(0.1),
                          child: Icon(
                            isScanIn
                                ? Icons.login_rounded
                                : Icons.logout_rounded,
                            color: isScanIn ? Colors.green : Colors.orange,
                          ),
                        ),
                        title: Text(
                          data['truckId'] ?? 'Unknown',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          '${data['type']} | Pos: ${data['checkpoint']}',
                        ),
                        trailing: Text(
                          DateFormat('HH:mm').format(time),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
