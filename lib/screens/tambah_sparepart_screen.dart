import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';

class TambahSparepartScreen extends StatefulWidget {
  const TambahSparepartScreen({super.key});

  @override
  State<TambahSparepartScreen> createState() => _TambahSparepartScreenState();
}

class _TambahSparepartScreenState extends State<TambahSparepartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _categoryController =
      TextEditingController(); // Kolom baru buat Kategori
  final _locationController = TextEditingController();
  final _qtyController = TextEditingController(text: '0');

  bool _isLoading = false;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _locationController.dispose();
    _qtyController.dispose();
    super.dispose();
  }

  Future<void> _scanQR() async {
    try {
      String? res = await SimpleBarcodeScanner.scanBarcode(
        context,
        barcodeAppBar: const BarcodeAppBar(
          appBarTitle: 'Scan Barcode / QR',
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
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kamera error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _simpanSparepartBaru() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        String itemName = _nameController.text.trim().toUpperCase();
        String safeId = itemName.replaceAll('/', '_');
        int initialQty = int.tryParse(_qtyController.text.trim()) ?? 0;

        // Cek dulu apakah barang udah pernah ada biar ga numpuk duplikat
        var existingDoc = await _db.collection('spareparts').doc(safeId).get();
        if (existingDoc.exists) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Barang ini sudah terdaftar di database!'),
                backgroundColor: Colors.orange,
              ),
            );
            setState(() => _isLoading = false);
          }
          return;
        }

        // =========================================================
        // SINKRONISASI DATABASE (NAMA KOLOM DISAMAIN KAYA YG LAMA)
        // =========================================================
        await _db.collection('spareparts').doc(safeId).set({
          'name': itemName,
          'quantity': initialQty,
          'category': _categoryController.text.trim(), // Sesuai DB lama
          'location': _locationController.text
              .trim(), // Gue tetep sedia payung sebelum hujan
          'LastUpdated':
              FieldValue.serverTimestamp(), // Pake L kapital sesuai DB lama lu
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sparepart Baru Berhasil Didaftarkan! 🎉'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context); // Balik ke menu sebelumnya
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal menyimpan: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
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
          'Tambah Master Sparepart',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daftarkan Barang Baru',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Masukkan detail sparepart baru yang belum pernah terdaftar di sistem gudang.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Nama Sparepart / Kode Barcode',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.inventory_2_outlined),
                          ),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Nama wajib diisi'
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
                          icon: const Icon(
                            Icons.qr_code_scanner,
                            size: 28,
                            color: Color(0xFF673AB7),
                          ),
                          onPressed: _scanQR,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // =========================================================
                  // INPUT KATEGORI BARU
                  // =========================================================
                  TextFormField(
                    controller: _categoryController,
                    decoration: const InputDecoration(
                      labelText: 'Kategori (Contoh: Local Supply)',
                      hintText: 'Cth: Local Supply, Consumable, dll',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi Penyimpanan / Rak (Opsional)',
                      hintText: 'Cth: Warehouse Port, Rak A2...',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Stok Awal Aktual',
                      hintText: 'Masukan stok fisik saat ini',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.numbers_rounded),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty)
                        return 'Stok awal wajib diisi';
                      return null;
                    },
                  ),
                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _simpanSparepartBaru,
                      icon: _isLoading
                          ? const SizedBox.shrink()
                          : const Icon(Icons.save_rounded),
                      label: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'SIMPAN KE DATABASE',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF673AB7),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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
