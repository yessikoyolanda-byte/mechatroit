import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MasterRuteScreen extends StatefulWidget {
  const MasterRuteScreen({super.key});

  @override
  State<MasterRuteScreen> createState() => _MasterRuteScreenState();
}

class _MasterRuteScreenState extends State<MasterRuteScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Master Rute Checkpoint',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('master_routes').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF673AB7)),
            );
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final routesDocs = snapshot.data?.docs ?? [];

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Konfigurasi Rute PT',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF333333),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total ${routesDocs.length} Perusahaan Terdaftar',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _bukaFormRute(context, null),
                          icon: const Icon(Icons.add_location_alt_rounded),
                          label: const Text(
                            'TAMBAH PT',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF673AB7),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: routesDocs.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.alt_route_rounded,
                                  size: 80,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Belum ada rute PT yang dikonfigurasi.',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: routesDocs.length,
                            itemBuilder: (context, index) {
                              var doc = routesDocs[index];
                              var data = doc.data() as Map<String, dynamic>;

                              String transporterName = doc.id;
                              List<dynamic> muatanRoute =
                                  data['muatanRoute'] ?? [];
                              List<dynamic> kosonganRoute =
                                  data['kosonganRoute'] ?? [];

                              return Card(
                                elevation: 3,
                                margin: const EdgeInsets.only(bottom: 16),
                                shadowColor: const Color(
                                  0xFF673AB7,
                                ).withOpacity(0.15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                color: Colors.white,
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.business_rounded,
                                                color: Color(0xFF673AB7),
                                                size: 24,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                transporterName,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF333333),
                                                ),
                                              ),
                                            ],
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.edit_note_rounded,
                                              color: Colors.blue,
                                              size: 28,
                                            ),
                                            onPressed: () =>
                                                _bukaFormRute(context, doc),
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 20),

                                      // Rute Muatan
                                      _buildRouteSummaryRow(
                                        '🟠 Rute Muatan:',
                                        muatanRoute,
                                        Colors.orange,
                                      ),
                                      const SizedBox(height: 12),

                                      // Rute Kosongan
                                      _buildRouteSummaryRow(
                                        '🟢 Rute Kosongan:',
                                        kosonganRoute,
                                        Colors.green,
                                      ),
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
          );
        },
      ),
    );
  }

  Widget _buildRouteSummaryRow(String title, List<dynamic> route, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 6),
        route.isEmpty
            ? const Text(
                'Belum diatur (Langsung WP ⇆ Port)',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                  fontStyle: FontStyle.italic,
                ),
              )
            : Wrap(
                spacing: 6,
                runSpacing: 6,
                children: route.map((cp) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: color.withOpacity(0.3)),
                    ),
                    child: Text(
                      cp.toString(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: color.withOpacity(0.9),
                      ),
                    ),
                  );
                }).toList(),
              ),
      ],
    );
  }

  void _bukaFormRute(BuildContext context, DocumentSnapshot? doc) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FormRutePage(doc: doc)),
    );
  }
}

// =======================================================================================
// FORM HALAMAN EDIT / TAMBAH CHECKPOINT PERUSAHAAN (SULTAN DESIGN)
// =======================================================================================
class FormRutePage extends StatefulWidget {
  final DocumentSnapshot? doc;
  const FormRutePage({super.key, this.doc});

  @override
  State<FormRutePage> createState() => _FormRutePageState();
}

class _FormRutePageState extends State<FormRutePage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final TextEditingController _ptController = TextEditingController();
  final TextEditingController _cpController = TextEditingController();

  List<String> _muatanRoute = [];
  List<String> _kosonganRoute = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.doc != null) {
      _ptController.text = widget.doc!.id;
      var data = widget.doc!.data() as Map<String, dynamic>;
      _muatanRoute = List<String>.from(data['muatanRoute'] ?? []);
      _kosonganRoute = List<String>.from(data['kosonganRoute'] ?? []);
    }
  }

  @override
  void dispose() {
    _ptController.dispose();
    _cpController.dispose();
    super.dispose();
  }

  void _addCheckpoint(bool isMuatan) {
    String cpName = _cpController.text.trim().toUpperCase();
    if (cpName.isEmpty) return;

    setState(() {
      if (isMuatan) {
        if (!_muatanRoute.contains(cpName)) _muatanRoute.add(cpName);
      } else {
        if (!_kosonganRoute.contains(cpName)) _kosonganRoute.add(cpName);
      }
      _cpController.clear();
    });
    Navigator.pop(context); // Tutup dialog input
  }

  void _showAddCheckpointDialog(bool isMuatan) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            isMuatan ? 'Tambah Pos Muatan' : 'Tambah Pos Kosongan',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: TextField(
            controller: _cpController,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: 'Cth: MONTOM / KM66 / LATAP',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('BATAL', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () => _addCheckpoint(isMuatan),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF673AB7),
                foregroundColor: Colors.white,
              ),
              child: const Text('TAMBAH'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _simpanMasterRute() async {
    String ptName = _ptController.text.trim().toUpperCase();
    if (ptName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama Perusahaan/PT wajib diisi!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _db.collection('master_routes').doc(ptName).set({
        'muatanRoute': _muatanRoute,
        'kosonganRoute': _kosonganRoute,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Konfigurasi Rute PT Berhasil Disimpan! 🚀'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: $e'),
            backgroundColor: Colors.red,
          ),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _hapusMasterRute() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Konfigurasi?'),
        content: Text(
          'Yakin mau hapus semua rute untuk ${_ptController.text}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('BATAL'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isSaving = true);
              await _db
                  .collection('master_routes')
                  .doc(widget.doc!.id)
                  .delete();
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Konfigurasi Berhasil Dihapus! 🗑️'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
            child: const Text('HAPUS', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: Text(
          widget.doc == null ? 'Tambah Rute Baru' : 'Edit Rute PT',
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (widget.doc != null)
            IconButton(
              icon: const Icon(
                Icons.delete_forever_rounded,
                color: Colors.white,
                size: 28,
              ),
              onPressed: _hapusMasterRute,
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informasi Perusahaan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ptController,
                  enabled: widget.doc == null,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Nama Transporter / PT Pengangkut',
                    hintText: 'Cth: PT BORNEO PRIMA',
                    filled: true,
                    fillColor: widget.doc == null
                        ? Colors.white
                        : Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // SECTION JALUR MUATAN
                _buildRouteEditorSection(
                  title: '🟠 Urutan Pos Checkpoint (MUATAN)',
                  subtitle: 'Rute dari Timbangan WP menuju Timbangan Port',
                  routeList: _muatanRoute,
                  isMuatan: true,
                  color: Colors.orange,
                ),

                const SizedBox(height: 24),

                // SECTION JALUR KOSONGAN
                _buildRouteEditorSection(
                  title: '🟢 Urutan Pos Checkpoint (KOSONGAN)',
                  subtitle:
                      'Rute balik dari Timbangan Port menuju Timbangan WP',
                  routeList: _kosonganRoute,
                  isMuatan: false,
                  color: Colors.green,
                ),

                const SizedBox(height: 40),

                // TOMBOL SIMPAN
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _simpanMasterRute,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF673AB7),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'SIMPAN KONFIGURASI RUTE',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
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

  Widget _buildRouteEditorSection({
    required String title,
    required String subtitle,
    required List<String> routeList,
    required bool isMuatan,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.add_circle_outline_rounded,
                  color: color,
                  size: 28,
                ),
                onPressed: () => _showAddCheckpointDialog(isMuatan),
              ),
            ],
          ),
          const Divider(height: 20),
          routeList.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12.0),
                  child: Center(
                    child: Text(
                      'Belum ada pos ditambahkan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: routeList.length,
                  itemBuilder: (context, index) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 10,
                                backgroundColor: color,
                                child: Text(
                                  '${index + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                routeList[index],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              if (index > 0)
                                IconButton(
                                  icon: const Icon(
                                    Icons.arrow_upward_rounded,
                                    size: 18,
                                    color: Colors.grey,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      String temp = routeList[index];
                                      routeList[index] = routeList[index - 1];
                                      routeList[index - 1] = temp;
                                    });
                                  },
                                ),
                              if (index < routeList.length - 1)
                                IconButton(
                                  icon: const Icon(
                                    Icons.arrow_downward_rounded,
                                    size: 18,
                                    color: Colors.grey,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      String temp = routeList[index];
                                      routeList[index] = routeList[index + 1];
                                      routeList[index + 1] = temp;
                                    });
                                  },
                                ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() {
                                    routeList.removeAt(index);
                                  });
                                },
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
}
