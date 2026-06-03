import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';
import '../services/firebase_service.dart';

class PinjamToolScreen extends StatefulWidget {
  const PinjamToolScreen({super.key});

  @override
  State<PinjamToolScreen> createState() => _PinjamToolScreenState();
}

class _PinjamToolScreenState extends State<PinjamToolScreen> {
  final _idController = TextEditingController();
  String _statusAlat = '-';
  String? _selectedMechanic;
  List<String> _mechanicsList = [];
  bool _isLoading = false;
  bool _isAvailable = false;
  String _actualDocId = '';

  @override
  void initState() {
    super.initState();
    _loadMechanics();
  }

  Future<void> _loadMechanics() async {
    final mechanics = await FirebaseService().getMechanics();
    setState(() {
      _mechanicsList = mechanics;
    });
  }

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
          appBarTitle: 'Scan QR Pinjam',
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
        await _cekStatus();
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _cekStatus() async {
    final input = _idController.text.trim();
    if (input.isEmpty) return;

    setState(() => _statusAlat = 'Mencari...');

    try {
      var query = await FirebaseFirestore.instance
          .collection('tools')
          .where('toolId', isEqualTo: input)
          .get();
      if (query.docs.isEmpty) {
        var doc = await FirebaseFirestore.instance
            .collection('tools')
            .doc(input)
            .get();
        if (!doc.exists) {
          setState(() {
            _statusAlat = 'Alat tidak ditemukan';
            _isAvailable = false;
          });
          return;
        }
        _processToolData(doc);
      } else {
        _processToolData(query.docs.first);
      }
    } catch (e) {
      setState(() => _statusAlat = 'Error jaringan');
    }
  }

  void _processToolData(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final status = data['status'] ?? 'TERSEDIA';
    final name = data['name'] ?? 'Unknown Tool';

    setState(() {
      _actualDocId = doc.id;
      _idController.text = name;
      if (status == 'TERSEDIA') {
        _statusAlat = 'TERSEDIA (Siap dipinjam)';
        _isAvailable = true;
      } else {
        _statusAlat = 'SEDANG DIPINJAM (${data['currentHolderName'] ?? '-'})';
        _isAvailable = false;
      }
    });
  }

  Future<void> _submitPinjam() async {
    if (!_isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alat belum tersedia / belum di-scan!')),
      );
      return;
    }
    if (_selectedMechanic == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih nama peminjam dulu!')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('tools')
          .doc(_actualDocId)
          .update({
            'status': 'DIPINJAM',
            'borrowed': true,
            'currentHolderName': _selectedMechanic,
            'borrowTimestamp': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Berhasil Dipinjam! 🚀'),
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
          'Pinjam Tools',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '1. Scan QR Code Alat',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _idController,
                        // PERBAIKAN: readOnly dihapus biar bisa diketik scanner fisik, onSubmitted dipasang
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _cekStatus(),
                        decoration: const InputDecoration(
                          labelText: 'ID/Nama Alat (Scan QR)',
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
                const SizedBox(height: 12),
                Text(
                  'Status Alat: $_statusAlat',
                  style: TextStyle(
                    fontSize: 14,
                    color: _isAvailable ? Colors.green : Colors.grey.shade700,
                    fontStyle: FontStyle.italic,
                  ),
                ),

                const SizedBox(height: 30),
                const Text(
                  '2. Masukkan Nama Peminjam',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                  ),
                  hint: const Text('Pilih Peminjam'),
                  value: _selectedMechanic,
                  items: _mechanicsList
                      .map(
                        (String value) => DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        ),
                      )
                      .toList(),
                  onChanged: (newValue) =>
                      setState(() => _selectedMechanic = newValue),
                ),

                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitPinjam,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF673AB7),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            '3. Konfirmasi Pinjam',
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
