import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';
import '../models/data_models.dart';

class SparepartListScreen extends StatefulWidget {
  const SparepartListScreen({super.key});

  @override
  State<SparepartListScreen> createState() => _SparepartListScreenState();
}

class _SparepartListScreenState extends State<SparepartListScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // =================================================================
  // FITUR EDIT PAMUNGKAS: BISA NGEDIT ID DATABASE LANGSUNG!
  // =================================================================
  void _bukaFormEdit(
    String currentName,
    int currentQty,
    String currentLocation,
  ) {
    TextEditingController idController =
        TextEditingController(); // KUNCI BARU: ID CONTROLLER
    TextEditingController nameController = TextEditingController(
      text: currentName,
    );
    TextEditingController catController = TextEditingController();
    TextEditingController locController = TextEditingController(
      text: currentLocation,
    );

    bool isFetchingData = true;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Waktu modal kebuka, tarik ID asli sama Kategorinya!
            if (isFetchingData) {
              _db
                  .collection('spareparts')
                  .where('name', isEqualTo: currentName)
                  .where('quantity', isEqualTo: currentQty)
                  .limit(1)
                  .get()
                  .then((snapshot) {
                    if (snapshot.docs.isNotEmpty && mounted) {
                      setModalState(() {
                        idController.text = snapshot
                            .docs
                            .first
                            .id; // Tarik Document ID aslinya!
                        catController.text =
                            snapshot.docs.first.data()['category'] ?? '';
                        isFetchingData = false;
                      });
                    } else {
                      if (mounted) setModalState(() => isFetchingData = false);
                    }
                  });
            }

            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: bottomInset + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      children: const [
                        Icon(
                          Icons.edit_note_rounded,
                          color: Colors.blue,
                          size: 28,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Edit Data Sparepart',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Ubah ID, nama, kategori, atau lokasi penyimpanan barang.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 24),

                    isFetchingData
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20.0),
                              child: CircularProgressIndicator(
                                color: Colors.blue,
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              // ===============================================
                              // INPUT FIELD BARU: ID SPAREPART
                              // ===============================================
                              TextField(
                                controller: idController,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: InputDecoration(
                                  labelText: 'ID Sparepart / Document ID',
                                  filled: true,
                                  fillColor: Colors.blue.shade50,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.blue.shade200,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              TextField(
                                controller: nameController,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: InputDecoration(
                                  labelText: 'Nama Sparepart Baru',
                                  filled: true,
                                  fillColor: Colors.blue.shade50,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.blue.shade200,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              TextField(
                                controller: catController,
                                decoration: InputDecoration(
                                  labelText: 'Kategori',
                                  hintText: 'Cth: Local Supply',
                                  filled: true,
                                  fillColor: Colors.blue.shade50,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.blue.shade200,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              TextField(
                                controller: locController,
                                decoration: InputDecoration(
                                  labelText: 'Lokasi Rak / Penyimpanan',
                                  filled: true,
                                  fillColor: Colors.blue.shade50,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.blue.shade200,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 30),

                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue.shade600,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: isSaving
                                      ? null
                                      : () async {
                                          String newId = idController.text
                                              .trim()
                                              .toUpperCase();
                                          String newName = nameController.text
                                              .trim()
                                              .toUpperCase();
                                          String newCat = catController.text
                                              .trim();
                                          String newLoc = locController.text
                                              .trim();

                                          if (newId.isEmpty ||
                                              newName.isEmpty) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'ID dan Nama tidak boleh kosong!',
                                                ),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                            return;
                                          }

                                          setModalState(() => isSaving = true);

                                          try {
                                            // Cari dokumen aslinya dulu
                                            var snapshot = await _db
                                                .collection('spareparts')
                                                .where(
                                                  'name',
                                                  isEqualTo: currentName,
                                                )
                                                .where(
                                                  'quantity',
                                                  isEqualTo: currentQty,
                                                )
                                                .limit(1)
                                                .get();

                                            if (snapshot.docs.isNotEmpty) {
                                              var oldDoc = snapshot.docs.first;
                                              String oldId = oldDoc.id;

                                              // ========================================================
                                              // LOGIKA CLONING: Kalau user ngerubah ID-nya!
                                              // ========================================================
                                              if (newId != oldId) {
                                                // Cek apakah ID baru udah dipake barang lain
                                                var checkNewId = await _db
                                                    .collection('spareparts')
                                                    .doc(newId)
                                                    .get();
                                                if (checkNewId.exists) {
                                                  if (mounted)
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'ID Sparepart ini sudah dipakai barang lain!',
                                                        ),
                                                        backgroundColor:
                                                            Colors.red,
                                                      ),
                                                    );
                                                  setModalState(
                                                    () => isSaving = false,
                                                  );
                                                  return;
                                                }

                                                // Copy semua data lama, timpa sama editan baru
                                                var dataToSave = oldDoc.data();
                                                dataToSave['name'] = newName;
                                                dataToSave['category'] = newCat;
                                                dataToSave['location'] = newLoc;
                                                dataToSave['LastUpdated'] =
                                                    FieldValue.serverTimestamp();

                                                // Bikin KTP baru (Document ID Baru)
                                                await _db
                                                    .collection('spareparts')
                                                    .doc(newId)
                                                    .set(dataToSave);

                                                // Hapus KTP lama
                                                await oldDoc.reference.delete();
                                              } else {
                                                // Kalau ID-nya ga dirubah, update biasa aja
                                                await oldDoc.reference.update({
                                                  'name': newName,
                                                  'category': newCat,
                                                  'location': newLoc,
                                                  'LastUpdated':
                                                      FieldValue.serverTimestamp(),
                                                });
                                              }

                                              // Sinkronisasi sistem Limit Pintar (Kalau nama berubah)
                                              if (newName != currentName) {
                                                String oldSafeId = currentName
                                                    .replaceAll('/', '_');
                                                String newSafeId = newName
                                                    .replaceAll('/', '_');

                                                var limitDoc = await _db
                                                    .collection(
                                                      'sparepart_limits',
                                                    )
                                                    .doc(oldSafeId)
                                                    .get();
                                                if (limitDoc.exists) {
                                                  await _db
                                                      .collection(
                                                        'sparepart_limits',
                                                      )
                                                      .doc(newSafeId)
                                                      .set(limitDoc.data()!);
                                                  await limitDoc.reference
                                                      .delete();
                                                }
                                              }

                                              if (mounted) {
                                                Navigator.pop(context);
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Data berhasil di-update! 📝',
                                                    ),
                                                    backgroundColor:
                                                        Colors.green,
                                                  ),
                                                );
                                              }
                                            } else {
                                              if (mounted)
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Data tidak ditemukan di sistem!',
                                                    ),
                                                    backgroundColor: Colors.red,
                                                  ),
                                                );
                                            }
                                          } catch (e) {
                                            if (mounted)
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Gagal update: $e',
                                                  ),
                                                  backgroundColor: Colors.red,
                                                ),
                                              );
                                          } finally {
                                            if (mounted)
                                              setModalState(
                                                () => isSaving = false,
                                              );
                                          }
                                        },
                                  child: isSaving
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text(
                                          'SIMPAN PERUBAHAN',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // =================================================================
  // FITUR HAPUS UPDATE DEWA: ANTI SALAH HAPUS DATA DUPLIKAT!
  // =================================================================
  void _konfirmasiHapus(String itemName, int itemQty) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: const [
              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
              SizedBox(width: 8),
              Text(
                'Hapus Sparepart?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
            ],
          ),
          content: Text(
            'Yakin mau hapus "$itemName" (Stok: $itemQty) dari database?\n\nData yang dihapus tidak bisa dikembalikan lagi bosku!',
            style: const TextStyle(fontSize: 14, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'BATAL',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () async {
                Navigator.pop(context);
                try {
                  var snapshot = await _db
                      .collection('spareparts')
                      .where('name', isEqualTo: itemName)
                      .where('quantity', isEqualTo: itemQty)
                      .limit(1)
                      .get();

                  for (var doc in snapshot.docs) {
                    await doc.reference.delete();
                  }

                  String safeId = itemName.replaceAll('/', '_');
                  await _db.collection('sparepart_limits').doc(safeId).delete();

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Sapu bersih! Sparepart berhasil dihapus! 🗑️',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Gagal menghapus: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text(
                'YA, HAPUS!',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  // =================================================================
  // BOTTOM SHEET SULTAN BUAT NGATUR MIN-MAX & MANDATORY
  // =================================================================
  void _aturSistemPintar(String itemName, Map<String, dynamic> currentLimit) {
    bool isMandatory = currentLimit['mandatory'] ?? false;
    TextEditingController minController = TextEditingController(
      text: (currentLimit['min'] ?? 0).toString(),
    );
    TextEditingController maxController = TextEditingController(
      text: (currentLimit['max'] ?? 0).toString(),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: bottomInset + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      'Sistem Pintar Sparepart',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    Text(
                      itemName,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF673AB7),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isMandatory
                            ? const Color(0xFF673AB7).withOpacity(0.1)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isMandatory
                              ? const Color(0xFF673AB7)
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: SwitchListTile(
                        title: const Text(
                          'Jadikan Item Mandatory',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: const Text(
                          'Sistem akan memantau stok barang ini secara ketat.',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: isMandatory,
                        activeColor: const Color(0xFF673AB7),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) =>
                            setModalState(() => isMandatory = val),
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (isMandatory) ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: minController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Batas Minimum',
                                hintText: 'Cth: 5',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextField(
                              controller: maxController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Batas Maksimum',
                                hintText: 'Cth: 20',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                    ],

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF673AB7),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          String safeId = itemName.replaceAll('/', '_');
                          int minVal = int.tryParse(minController.text) ?? 0;
                          int maxVal = int.tryParse(maxController.text) ?? 0;

                          await _db
                              .collection('sparepart_limits')
                              .doc(safeId)
                              .set({
                                'mandatory': isMandatory,
                                'min': minVal,
                                'max': maxVal,
                              }, SetOptions(merge: true));

                          if (mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Konfigurasi Sistem Pintar Disimpan! 🧠',
                                ),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        },
                        child: const Text(
                          'SIMPAN PENGATURAN',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // =================================================================
  // DIALOG DAFTAR BELANJA (MUNCUL KALAU ADA YANG KRITIS)
  // =================================================================
  void _lihatDaftarBelanja(List<Map<String, dynamic>> kritisList) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: const [
              Icon(
                Icons.shopping_cart_checkout_rounded,
                color: Color(0xFFE53935),
              ),
              SizedBox(width: 8),
              Text(
                'Harus Segera Dibeli!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFE53935),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: kritisList.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                var item = kritisList[index];
                int butuh = item['max'] - item['qty'];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    item['name'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    'Sisa Stok: ${item['qty']} (Min: ${item['min']})',
                    style: const TextStyle(color: Colors.red),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Beli $butuh',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'TUTUP',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Daftar Stok Sparepart',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Cari nama sparepart...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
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
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFF673AB7)),
                ),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collection('sparepart_limits').snapshots(),
              builder: (context, limitsSnapshot) {
                Map<String, Map<String, dynamic>> limitsMap = {};
                if (limitsSnapshot.hasData) {
                  for (var doc in limitsSnapshot.data!.docs) {
                    limitsMap[doc.id] = doc.data() as Map<String, dynamic>;
                  }
                }

                return StreamBuilder<List<Sparepart>>(
                  stream: _firebaseService.getSparepartsStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !limitsSnapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF673AB7),
                        ),
                      );
                    }
                    if (snapshot.hasError)
                      return Center(child: Text('Error: ${snapshot.error}'));
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(
                        child: Text(
                          'Belum ada data sparepart di Gudang.',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      );
                    }

                    final allSpareparts = snapshot.data!;

                    List<Map<String, dynamic>> kritisList = [];
                    for (var item in allSpareparts) {
                      String safeId = item.name.replaceAll('/', '_');
                      var limit = limitsMap[safeId];
                      if (limit != null && limit['mandatory'] == true) {
                        int min = limit['min'] ?? 0;
                        if (item.quantity <= min) {
                          kritisList.add({
                            'name': item.name,
                            'qty': item.quantity,
                            'min': min,
                            'max': limit['max'] ?? 0,
                          });
                        }
                      }
                    }

                    final filteredSpareparts = allSpareparts.where((item) {
                      return item.name.toLowerCase().contains(
                        _searchQuery.toLowerCase(),
                      );
                    }).toList();

                    return Column(
                      children: [
                        if (kritisList.isNotEmpty) ...[
                          Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE53935),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.red.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Sistem Pintar: Stok Kritis!',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        '${kritisList.length} barang mandatory sudah dibawah batas minimum.',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton(
                                  onPressed: () =>
                                      _lihatDaftarBelanja(kritisList),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.red,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    minimumSize: const Size(0, 36),
                                  ),
                                  child: const Text(
                                    'CEK',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4CAF50).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF4CAF50).withOpacity(0.5),
                              ),
                            ),
                            child: Row(
                              children: const [
                                Icon(
                                  Icons.verified_user_rounded,
                                  color: Color(0xFF4CAF50),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Sistem Pintar: Semua stok sparepart mandatory dalam kondisi AMAN.',
                                    style: TextStyle(
                                      color: Color(0xFF2E7D32),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 8),

                        if (filteredSpareparts.isEmpty)
                          const Expanded(
                            child: Center(
                              child: Text(
                                'Sparepart tidak ditemukan.',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              itemCount: filteredSpareparts.length,
                              itemBuilder: (context, index) {
                                final item = filteredSpareparts[index];
                                String safeId = item.name.replaceAll('/', '_');
                                var limitData = limitsMap[safeId] ?? {};

                                bool isMandatory =
                                    limitData['mandatory'] ?? false;
                                int minStock = limitData['min'] ?? 0;
                                int maxStock = limitData['max'] ?? 0;
                                bool isKritis =
                                    isMandatory && item.quantity <= minStock;

                                return Card(
                                  elevation: isKritis ? 4 : 1,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shadowColor: isKritis
                                      ? Colors.red.withOpacity(0.4)
                                      : Colors.black12,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: isKritis
                                          ? Colors.red
                                          : Colors.grey.shade200,
                                      width: isKritis ? 1.5 : 1,
                                    ),
                                  ),
                                  color: isKritis
                                      ? Colors.red.shade50
                                      : Colors.white,
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        // --- BAGIAN KIRI: NAMA & LOKASI ---
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.name,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                  color: isKritis
                                                      ? Colors.red.shade900
                                                      : Colors.black87,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                'Lokasi: ${item.location?.isNotEmpty == true ? item.location : '-'}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                              if (isMandatory) ...[
                                                const SizedBox(height: 8),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.blue.shade50,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          6,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    'Mandatory | Min: $minStock | Max: $maxStock',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          Colors.blue.shade800,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),

                                        const SizedBox(width: 12),

                                        // --- BAGIAN KANAN: STOK QTY, SETTING & DELETE ---
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            // Kotak Info Qty
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 10,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isKritis
                                                    ? Colors.red
                                                    : (item.quantity > 0
                                                          ? Colors.green.shade50
                                                          : Colors
                                                                .grey
                                                                .shade100),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    'Stok',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: isKritis
                                                          ? Colors.white70
                                                          : Colors
                                                                .grey
                                                                .shade600,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${item.quantity}',
                                                    style: TextStyle(
                                                      fontSize: 22,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: isKritis
                                                          ? Colors.white
                                                          : (item.quantity > 0
                                                                ? Colors
                                                                      .green
                                                                      .shade700
                                                                : Colors
                                                                      .black87),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 4),

                                            // Kolom numpuk tombol
                                            Column(
                                              children: [
                                                // Tombol Edit (Pensil Biru)
                                                IconButton(
                                                  icon: const Icon(
                                                    Icons.edit_note_rounded,
                                                    color: Colors.blue,
                                                    size: 24,
                                                  ),
                                                  tooltip: 'Edit Sparepart',
                                                  constraints:
                                                      const BoxConstraints(),
                                                  padding: const EdgeInsets.all(
                                                    4,
                                                  ),
                                                  onPressed: () =>
                                                      _bukaFormEdit(
                                                        item.name,
                                                        item.quantity,
                                                        item.location ?? '',
                                                      ),
                                                ),
                                                const SizedBox(height: 6),
                                                // Tombol Setting Gerigi
                                                IconButton(
                                                  icon: Icon(
                                                    Icons
                                                        .settings_suggest_rounded,
                                                    color: isMandatory
                                                        ? const Color(
                                                            0xFF673AB7,
                                                          )
                                                        : Colors.grey.shade400,
                                                    size: 24,
                                                  ),
                                                  tooltip: 'Atur Limit',
                                                  constraints:
                                                      const BoxConstraints(),
                                                  padding: const EdgeInsets.all(
                                                    4,
                                                  ),
                                                  onPressed: () =>
                                                      _aturSistemPintar(
                                                        item.name,
                                                        limitData,
                                                      ),
                                                ),
                                                const SizedBox(height: 6),
                                                // Tombol Hapus PENGAMAN BARU!
                                                IconButton(
                                                  icon: Icon(
                                                    Icons
                                                        .delete_outline_rounded,
                                                    color: Colors.red.shade300,
                                                    size: 24,
                                                  ),
                                                  tooltip: 'Hapus Sparepart',
                                                  constraints:
                                                      const BoxConstraints(),
                                                  padding: const EdgeInsets.all(
                                                    4,
                                                  ),
                                                  onPressed: () =>
                                                      _konfirmasiHapus(
                                                        item.name,
                                                        item.quantity,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ],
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
    );
  }
}
