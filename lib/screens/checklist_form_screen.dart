import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:typed_data';

class ChecklistFormScreen extends StatefulWidget {
  final String machineId;
  const ChecklistFormScreen({super.key, required this.machineId});

  @override
  State<ChecklistFormScreen> createState() => _ChecklistFormScreenState();
}

class _ChecklistFormScreenState extends State<ChecklistFormScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  // Nyimpen jawaban mekanik: item_name -> (status, notes, photoUrl, isUploading)
  final Map<String, Map<String, dynamic>> _answers = {};

  // ========================================================
  // KUNCI ANTI MENTAL: BIKIN VARIABEL FUTURE DI SINI
  // ========================================================
  late Future<DocumentSnapshot> _templateFuture;

  @override
  void initState() {
    super.initState();
    // ========================================================
    // LOAD DATA CUMA 1 KALI PAS LAYAR DIBUKA, BUKAN TIAP SETSTATE
    // ========================================================
    _templateFuture = _db
        .collection('checklist_templates')
        .doc(widget.machineId)
        .get();
  }

  // Fungsi Buat Buka Kamera & Upload ke Firebase Storage
  Future<void> _takePhoto(String itemName) async {
    try {
      // TRIK KHUSUS WEB: Pakai gallery di web bakal buka opsi "Take Photo (Kamera) / Browse Files" di HP.
      // Ini jauh lebih stabil dan anti MissingPluginException!
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 60,
      );

      if (photo != null) {
        setState(() => _answers[itemName]!['isUploading'] = true);

        Uint8List fileBytes = await photo.readAsBytes();
        String fileName =
            'checklist_${DateTime.now().millisecondsSinceEpoch}.jpg';

        Reference ref = FirebaseStorage.instance.ref().child(
          'checklist_photos/$fileName',
        );
        UploadTask uploadTask = ref.putData(
          fileBytes,
          SettableMetadata(contentType: 'image/jpeg'),
        );

        TaskSnapshot snapshot = await uploadTask;
        String downloadUrl = await snapshot.ref.getDownloadURL();

        setState(() {
          _answers[itemName]!['photoUrl'] = downloadUrl;
          _answers[itemName]!['isUploading'] = false;
        });

        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto berhasil diunggah! 📸'),
              backgroundColor: Colors.green,
            ),
          );
      }
    } catch (e) {
      setState(() => _answers[itemName]!['isUploading'] = false);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal ambil foto: $e'),
            backgroundColor: Colors.red,
          ),
        );
    }
  }

  Future<void> _submitChecklist(List<dynamic> items) async {
    if (_answers.length < items.length ||
        _answers.values.any((ans) => ans['status'] == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap isi status OK / NOT OK untuk semua item!'),
        ),
      );
      return;
    }

    if (_answers.values.any((ans) => ans['isUploading'] == true)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tunggu proses upload foto selesai!')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final prefs = await SharedPreferences.getInstance();
      final username =
          prefs.getString('logged_in_user_name') ??
          user?.displayName ??
          'Unknown';

      var batch = _db.batch();

      for (var item in items) {
        String itemName = item['item'];
        String standard = item['standard'] ?? '-';
        var answer = _answers[itemName]!;

        var docRef = _db.collection('checklist_results').doc();
        batch.set(docRef, {
          'id': docRef.id,
          'machineId': widget.machineId,
          'machineName': widget.machineId,
          'checklistItem': itemName,
          'standard': standard,
          'checked': true,
          'status': answer['status'] == 'NOT OK' ? 'OPEN' : 'OK',
          'notes': answer['notes'],
          'photoUrl': answer['photoUrl'],
          'timestamp': FieldValue.serverTimestamp(),
          'userId': user?.uid ?? 'unknown',
          'userName': username,
        });
      }

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Checklist Berhasil Disimpan! 🚀'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: Text(
          'Checklist: ${widget.machineId}',
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        // ========================================================
        // KITA PAKAI VARIABEL FUTURE YANG UDAH DI-LOAD DI INITSTATE!
        // ========================================================
        future: _templateFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || !snapshot.data!.exists)
            return const Center(child: Text('Template mesin tidak ditemukan.'));

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final items = data['items'] as List<dynamic>? ?? [];

          if (items.isEmpty)
            return const Center(
              child: Text('Tidak ada item checklist untuk mesin ini.'),
            );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: 16.0,
                  top: 20.0,
                  bottom: 8.0,
                ),
                child: Text(
                  widget.machineId,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
              ),

              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final itemName = item['item'] ?? 'Unknown Item';
                    final standard = item['standard'] ?? '-';

                    if (!_answers.containsKey(itemName)) {
                      _answers[itemName] = {
                        'status': null,
                        'notes': '',
                        'photoUrl': null,
                        'isUploading': false,
                      };
                    }

                    return Card(
                      elevation: 1,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.shade300, width: 1),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              itemName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFF333333),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Standar: $standard',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 12),

                            Row(
                              children: [
                                Row(
                                  children: [
                                    Radio<String>(
                                      value: 'OK',
                                      groupValue: _answers[itemName]!['status'],
                                      activeColor: const Color(0xFF673AB7),
                                      onChanged: (val) => setState(
                                        () =>
                                            _answers[itemName]!['status'] = val,
                                      ),
                                    ),
                                    const Text(
                                      'OK',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 16),
                                Row(
                                  children: [
                                    Radio<String>(
                                      value: 'NOT OK',
                                      groupValue: _answers[itemName]!['status'],
                                      activeColor: const Color(0xFF673AB7),
                                      onChanged: (val) => setState(
                                        () =>
                                            _answers[itemName]!['status'] = val,
                                      ),
                                    ),
                                    const Text(
                                      'NOT OK',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            if (_answers[itemName]!['status'] == 'NOT OK') ...[
                              const SizedBox(height: 12),
                              TextField(
                                onChanged: (val) =>
                                    _answers[itemName]!['notes'] = val,
                                decoration: InputDecoration(
                                  hintText: 'Catatan Temuan',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              if (_answers[itemName]!['photoUrl'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12.0),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      _answers[itemName]!['photoUrl'],
                                      height: 120,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),

                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _answers[itemName]!['isUploading']
                                      ? null
                                      : () => _takePhoto(itemName),
                                  icon: _answers[itemName]!['isUploading']
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Icon(
                                          _answers[itemName]!['photoUrl'] ==
                                                  null
                                              ? Icons.camera_alt
                                              : Icons.check_circle,
                                        ),
                                  label: Text(
                                    _answers[itemName]!['isUploading']
                                        ? 'Mengunggah Foto...'
                                        : (_answers[itemName]!['photoUrl'] ==
                                                  null
                                              ? 'Ambil Foto'
                                              : 'Foto Tersimpan (Ambil Ulang)'),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        _answers[itemName]!['photoUrl'] == null
                                        ? const Color(0xFF673AB7)
                                        : Colors.green,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              Container(
                padding: const EdgeInsets.all(16),
                color: const Color(0xFFFCF9FF),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : () => _submitChecklist(items),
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
                            'Submit Checklist',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
