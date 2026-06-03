import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';

class KembaliToolScreen extends StatefulWidget {
  const KembaliToolScreen({super.key});

  @override
  State<KembaliToolScreen> createState() => _KembaliToolScreenState();
}

class _KembaliToolScreenState extends State<KembaliToolScreen> {
  final _idController =
      TextEditingController(); // PERBAIKAN: Tambah Controller biar scanner bisa ngetik
  String _statusMessage = 'Silakan scan alat...';
  bool _isReadyToReturn = false;
  bool _isLoading = false;
  String _actualDocId = '';

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  Future<void> _scanQR() async {
    try {
      String? res = await SimpleBarcodeScanner.scanBarcode(
        context,
        barcodeAppBar: const BarcodeAppBar(
          appBarTitle: 'Scan QR Kembali',
          centerTitle: false,
          enableBackButton: true,
          backButtonIcon: Icon(Icons.arrow_back, color: Colors.white),
        ),
        isShowFlashIcon: true,
        delayMillis: 500,
        cameraFace: CameraFace.back,
      );

      if (res != null && res != '-1' && res.isNotEmpty) {
        setState(() => _idController.text = res);
        await _cekAlatPinjaman();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _cekAlatPinjaman() async {
    final input = _idController.text.trim();
    if (input.isEmpty) return;

    setState(() {
      _statusMessage = 'Mencari data alat...';
      _isReadyToReturn = false;
    });

    try {
      var query = await FirebaseFirestore.instance
          .collection('tools')
          .where('toolId', isEqualTo: input)
          .get();
      DocumentSnapshot? doc;

      if (query.docs.isEmpty) {
        var docById = await FirebaseFirestore.instance
            .collection('tools')
            .doc(input)
            .get();
        if (docById.exists) doc = docById;
      } else {
        doc = query.docs.first;
      }

      if (doc == null) {
        setState(() => _statusMessage = 'Alat tidak ditemukan di database.');
        return;
      }

      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] ?? 'TERSEDIA';
      final name = data['name'] ?? input;

      if (status == 'TERSEDIA') {
        setState(
          () => _statusMessage =
              '$name\nAlat ini sedang TIDAK DIPINJAM (Tersedia).',
        );
      } else {
        setState(() {
          _actualDocId = doc!.id;
          _statusMessage =
              '$name\nDipinjam oleh: ${data['currentHolderName'] ?? '-'}';
          _isReadyToReturn = true;
        });
      }
    } catch (e) {
      setState(() => _statusMessage = 'Error jaringan.');
    }
  }

  Future<void> _submitKembali() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('tools')
          .doc(_actualDocId)
          .update({
            'status': 'TERSEDIA',
            'borrowed': false,
            'currentHolderName': null,
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alat Berhasil Dikembalikan! 🚀'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Kembalikan Alat',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '1. Scan QR Code Alat',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),

                // PERBAIKAN: Ditambahin Row + TextField biar scanner fisik ada tempat ngetik
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _idController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _cekAlatPinjaman(),
                        decoration: const InputDecoration(
                          labelText: 'ID/Nama Alat',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      height: 55,
                      width: 55,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.qr_code_scanner, size: 28),
                        onPressed: _scanQR,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 40),
                Text(
                  _statusMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade800),
                ),
                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isReadyToReturn && !_isLoading
                        ? _submitKembali
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isReadyToReturn
                          ? const Color(0xFF673AB7)
                          : Colors.grey.shade300,
                      foregroundColor: _isReadyToReturn
                          ? Colors.white
                          : Colors.grey.shade600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: _isReadyToReturn ? 2 : 0,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            '2. Konfirmasi Pengembalian',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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
