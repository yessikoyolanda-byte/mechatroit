import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';
import '../services/firebase_service.dart';

class StockOpnameScreen extends StatefulWidget {
  const StockOpnameScreen({super.key});

  @override
  State<StockOpnameScreen> createState() => _StockOpnameScreenState();
}

class _StockOpnameScreenState extends State<StockOpnameScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _actualQtyController = TextEditingController();
  final _notesController = TextEditingController();

  bool _isLoading = false;
  String _currentStock = '-';
  final FirebaseService _firebaseService = FirebaseService();

  @override
  void dispose() {
    _nameController.dispose();
    _actualQtyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _scanQR() async {
    try {
      String? res = await SimpleBarcodeScanner.scanBarcode(
        context,
        barcodeAppBar: const BarcodeAppBar(
          appBarTitle: 'Scan QR Opname',
          centerTitle: false,
          enableBackButton: true,
          backButtonIcon: Icon(Icons.arrow_back, color: Colors.white),
        ),
        isShowFlashIcon: true,
        delayMillis: 500,
        cameraFace: CameraFace.back,
      );

      if (res != null && res != '-1' && res.isNotEmpty) {
        setState(() => _nameController.text = res);
        await _cekStok();
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kamera error: $e'),
            backgroundColor: Colors.red,
          ),
        );
    }
  }

  Future<void> _cekStok() async {
    final input = _nameController.text.trim();
    if (input.isEmpty) return;

    setState(() => _currentStock = 'Mencari...');

    try {
      final db = FirebaseFirestore.instance;

      var docById = await db.collection('spareparts').doc(input).get();
      if (docById.exists) {
        setState(() {
          _nameController.text = docById.data()?['name'] ?? input;
          _currentStock = docById.data()?['quantity'].toString() ?? '0';
        });
        return;
      }

      var queryByIdField = await db
          .collection('spareparts')
          .where('sparepartId', isEqualTo: input)
          .get();
      if (queryByIdField.docs.isNotEmpty) {
        setState(() {
          _nameController.text =
              queryByIdField.docs.first.data()['name'] ?? input;
          _currentStock = queryByIdField.docs.first
              .data()['quantity']
              .toString();
        });
        return;
      }

      // Cek Nama Persis (Anti Bug Kapital)
      var queryByName = await db
          .collection('spareparts')
          .where('name', isEqualTo: input)
          .get();
      if (queryByName.docs.isNotEmpty) {
        setState(() {
          _currentStock = queryByName.docs.first.data()['quantity'].toString();
        });
        return;
      }

      // Fallback Uppercase
      var queryByNameUpper = await db
          .collection('spareparts')
          .where('name', isEqualTo: input.toUpperCase())
          .get();
      if (queryByNameUpper.docs.isNotEmpty) {
        setState(() {
          _nameController.text =
              queryByNameUpper.docs.first.data()['name'] ?? input;
          _currentStock = queryByNameUpper.docs.first
              .data()['quantity']
              .toString();
        });
        return;
      }

      setState(() => _currentStock = '0 (Tidak Ditemukan di Sistem)');
    } catch (e) {
      setState(() => _currentStock = 'Error jaringan');
    }
  }

  Future<void> _submitData() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        await _firebaseService.performStockOpname(
          _nameController.text.trim(), // PERBAIKAN: Tanpa toUpperCase
          int.parse(_actualQtyController.text.trim()),
          _notesController.text.trim(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Stock Opname Berhasil Disimpan! 🚀'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$e'), backgroundColor: Colors.red),
          );
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Stock Opname',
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _nameController,
                          // PERBAIKAN: MaxLines dicabut, Auto-Submit dipasang
                          textInputAction: TextInputAction.search,
                          onFieldSubmitted: (_) => _cekStok(),
                          decoration: const InputDecoration(
                            labelText: 'Nama Sparepart (Scan QR)',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          textCapitalization: TextCapitalization.characters,
                          validator: (value) => value == null || value.isEmpty
                              ? 'Wajib diisi'
                              : null,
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

                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      onPressed: _cekStok,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF673AB7),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        'Cek Stok Sistem',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Stok di Sistem saat ini: $_currentStock',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),

                  TextFormField(
                    controller: _actualQtyController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Jumlah Fisik Aktual',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty)
                        return 'Jumlah fisik wajib diisi';
                      if (int.tryParse(value) == null || int.parse(value) < 0)
                        return 'Tidak boleh negatif';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Penyesuaian',
                      hintText: 'Misal: Hilang, Rusak, atau Lebih',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submitData,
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
                              'Simpan Opname',
                              style: TextStyle(
                                fontSize: 18,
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
      ),
    );
  }
}
