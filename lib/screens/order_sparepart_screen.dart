import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/firebase_service.dart';

class OrderSparepartScreen extends StatefulWidget {
  const OrderSparepartScreen({super.key});

  @override
  State<OrderSparepartScreen> createState() => _OrderSparepartScreenState();
}

class _OrderSparepartScreenState extends State<OrderSparepartScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseService _firebaseService = FirebaseService();
  final TextEditingController _qtyController = TextEditingController();

  String? _selectedMachine;
  String? _selectedPartId;
  String? _selectedPartName;
  int _currentStock = 0;

  bool _isLoading = false;
  bool _isInitLoading = true;

  List<String> _machineList = [];
  List<Map<String, dynamic>> _sparepartList = [];
  List<Map<String, dynamic>> _orderList = [];

  @override
  void initState() {
    super.initState();
    _loadDropdownData();
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  Future<void> _loadDropdownData() async {
    try {
      var machineSnap = await _db.collection('checklist_templates').get();
      List<String> machines = machineSnap.docs.map((doc) => doc.id).toList();

      var partSnap = await _db.collection('spareparts').get();
      List<Map<String, dynamic>> parts = partSnap.docs.map((doc) {
        var data = doc.data();
        data['docId'] = doc.id;
        return data;
      }).toList();

      parts.sort((a, b) {
        String nameA = a['name']?.toString() ?? 'Unknown';
        String nameB = b['name']?.toString() ?? 'Unknown';
        return nameA.toLowerCase().compareTo(nameB.toLowerCase());
      });

      setState(() {
        _machineList = machines;
        _sparepartList = parts;
        _isInitLoading = false;
      });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memuat data: $e')));
      setState(() => _isInitLoading = false);
    }
  }

  void _showSparepartSearchDialog() {
    String searchQuery = '';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            var filteredParts = _sparepartList.where((p) {
              String partName = (p['name'] ?? '').toString().toLowerCase();
              return partName.contains(searchQuery.toLowerCase());
            }).toList();

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              titlePadding: const EdgeInsets.all(16),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 8,
              ),
              title: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Cari nama sparepart...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFF673AB7),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
                onChanged: (val) {
                  setDialogState(() {
                    searchQuery = val;
                  });
                },
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 400,
                child: filteredParts.isEmpty
                    ? const Center(
                        child: Text(
                          'Sparepart tidak ditemukan',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filteredParts.length,
                        itemBuilder: (context, index) {
                          var part = filteredParts[index];
                          return ListTile(
                            title: Text(
                              part['name']?.toString() ?? 'Unknown',
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            subtitle: Text('Stok: ${part['quantity']}'),
                            leading: const Icon(
                              Icons.settings,
                              color: Colors.grey,
                            ),
                            onTap: () {
                              Navigator.pop(context, part);
                            },
                          );
                        },
                      ),
              ),
            );
          },
        );
      },
    ).then((selectedPart) {
      if (selectedPart != null) {
        setState(() {
          _selectedPartId = selectedPart['docId'];
          _selectedPartName = selectedPart['name']?.toString() ?? 'Unknown';
          _currentStock = (selectedPart['quantity'] ?? 0).toInt();
        });
      }
    });
  }

  void _addToCart() {
    if (_selectedMachine == null ||
        _selectedPartId == null ||
        _qtyController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih mesin, sparepart, dan isi jumlah dulu!'),
        ),
      );
      return;
    }

    int qty = int.tryParse(_qtyController.text) ?? 0;
    if (qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jumlah harus lebih dari 0!')),
      );
      return;
    }

    setState(() {
      _orderList.add({
        'machineId': _selectedMachine,
        'partId': _selectedPartId,
        'partName': _selectedPartName,
        'qty': qty,
      });

      _selectedPartId = null;
      _selectedPartName = null;
      _qtyController.clear();
      _currentStock = 0;
    });
  }

  Future<void> _sendEmailToAdmin(String userName) async {
    String adminEmail = "admin.port@borneoprima.com";
    String subject = "[REQUEST SPAREPART] Permintaan Baru dari $userName";

    String body =
        "Halo Admin,\n\nBerikut adalah request sparepart terbaru dari $userName:\n\n";
    for (var i = 0; i < _orderList.length; i++) {
      var item = _orderList[i];
      body += "${i + 1}. Mesin: ${item['machineId']}\n";
      body += "   Sparepart: ${item['partName']}\n";
      body += "   Jumlah: ${item['qty']} Pcs\n\n";
    }
    body +=
        "Mohon agar dapat segera diproses.\nTerima kasih.\n\n(Pesan ini dibuat otomatis oleh Sistem PM Port)";

    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: adminEmail,
      query:
          'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );

    try {
      await launchUrl(emailLaunchUri);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal membuka aplikasi Email di perangkat ini.'),
          ),
        );
    }
  }

  Future<void> _submitOrders() async {
    if (_orderList.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final prefs = await SharedPreferences.getInstance();
      final username =
          prefs.getString('logged_in_user_name') ?? user?.displayName ?? 'User';

      await _firebaseService.submitPartOrders(_orderList);
      await _sendEmailToAdmin(username);

      if (mounted) {
        setState(() {
          _orderList.clear();
          _selectedMachine = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Request Disimpan & Email Disiapkan! 🚀'),
            backgroundColor: Colors.green,
          ),
        );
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
    if (_isInitLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFFCF9FF),
        appBar: AppBar(
          title: const Text(
            'Request Sparepart',
            style: TextStyle(color: Colors.white, fontSize: 20),
          ),
          backgroundColor: const Color(0xFF673AB7),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF673AB7)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Request Sparepart',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: const Icon(Icons.history_rounded, size: 28),
              tooltip: 'Riwayat & Status Order',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RiwayatOrderScreen()),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Pilih Mesin/Unit',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                  ),
                  hint: const Text('Pilih Mesin/Unit'),
                  value: _selectedMachine,
                  items: _machineList
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedMachine = val),
                ),

                const SizedBox(height: 20),
                const Divider(),
                const Text(
                  'Item Permintaan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                InkWell(
                  onTap: _showSparepartSearchDialog,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Pilih Sparepart',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _selectedPartName ?? 'Cari Sparepart...',
                            style: TextStyle(
                              color: _selectedPartName == null
                                  ? Colors.grey.shade600
                                  : Colors.black87,
                              fontSize: 16,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.search, color: Colors.grey),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 8),
                Text(
                  'Stok tersedia: ${_selectedPartId == null ? '-' : _currentStock}',
                  style: const TextStyle(color: Colors.black87),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Jumlah',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _addToCart,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF673AB7),
                        side: const BorderSide(color: Color(0xFF673AB7)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                      child: const Text('Tambah ke Daftar'),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                const Text(
                  'Daftar Permintaan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),

                Expanded(
                  child: _orderList.isEmpty
                      ? Center(
                          child: Text(
                            'Belum ada item ditambahkan.',
                            style: TextStyle(color: Colors.grey.shade500),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _orderList.length,
                          itemBuilder: (context, index) {
                            final item = _orderList[index];
                            return Card(
                              elevation: 1,
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                title: Text(
                                  item['partName'],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  'Untuk Mesin: ${item['machineId']}',
                                ),
                                trailing: Text(
                                  '${item['qty']} Pcs',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                                leading: IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => setState(
                                    () => _orderList.removeAt(index),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading || _orderList.isEmpty
                        ? null
                        : _submitOrders,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF673AB7),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Kirim Permintaan',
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

// =======================================================================================
// SCREEN BARU SULTAN: RIWAYAT ORDER & TRACKING STATUS (VERSI SMART FOLDER)
// =======================================================================================
class RiwayatOrderScreen extends StatefulWidget {
  const RiwayatOrderScreen({super.key});

  @override
  State<RiwayatOrderScreen> createState() => _RiwayatOrderScreenState();
}

class _RiwayatOrderScreenState extends State<RiwayatOrderScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String _userRole = 'user';
  String _userName = 'User';
  bool _isLoadingPrefs = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userRole = prefs.getString('user_role') ?? 'user';
      _userName = prefs.getString('logged_in_user_name') ?? 'User';
      _isLoadingPrefs = false;
    });
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return '-';
    DateTime date = timestamp.toDate();
    List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Ags',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  // Kodingan penentu warna tema folder & badge
  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PURCHASE_REQUEST':
      case 'PENDING':
        return Colors.orange;
      case 'APPROVED':
        return Colors.blue;
      case 'SHIPPED':
      case 'DIKIRIM':
        return Colors.purple;
      case 'COMPLETED':
      case 'SELESAI':
        return Colors.green;
      case 'REJECTED':
      case 'DITOLAK':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _getStatusColor(status),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  void _editStatusByAdmin(String docId, String currentStatus) {
    String selectedStatus = currentStatus;

    List<String> statusOptions = [
      'PURCHASE_REQUEST',
      'PENDING',
      'APPROVED',
      'SHIPPED',
      'COMPLETED',
      'REJECTED',
    ];

    if (!statusOptions.contains(selectedStatus)) {
      statusOptions.add(selectedStatus);
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Update Status Order',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pilih status terbaru untuk request ini:',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    value: selectedStatus,
                    items: statusOptions
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(s.replaceAll('_', ' ')),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null)
                        setDialogState(() => selectedStatus = val);
                    },
                  ),
                ],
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
                  onPressed: () async {
                    Navigator.pop(context);
                    try {
                      await _db.collection('part_orders').doc(docId).update({
                        'status': selectedStatus,
                        'LastUpdated': FieldValue.serverTimestamp(),
                      });
                      if (mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Status berhasil di-update! ✅'),
                            backgroundColor: Colors.green,
                          ),
                        );
                    } catch (e) {
                      if (mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Gagal update: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF673AB7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'SIMPAN',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Desain Kartu Item Tunggal
  Widget _buildOrderCard(DocumentSnapshot doc, bool isAdmin) {
    var data = doc.data() as Map<String, dynamic>;
    String partName = data['partName'] ?? 'Unknown Part';
    String machineId = data['machineId'] ?? '-';
    String reqBy = data['requestedBy'] ?? '-';
    int qty = (data['quantityRequested'] ?? 0).toInt();
    String status = data['status'] ?? 'PENDING';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    partName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF333333),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                isAdmin
                    ? InkWell(
                        onTap: () => _editStatusByAdmin(doc.id, status),
                        borderRadius: BorderRadius.circular(20),
                        child: _buildStatusBadge(status),
                      )
                    : _buildStatusBadge(status),
              ],
            ),
            const Divider(height: 24, thickness: 1, color: Colors.black12),
            Row(
              children: [
                const Icon(
                  Icons.precision_manufacturing_rounded,
                  size: 16,
                  color: Colors.grey,
                ),
                const SizedBox(width: 6),
                Text(
                  'Untuk Mesin: $machineId',
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.numbers_rounded, size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  'Jumlah: $qty Pcs',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Di-request oleh:',
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                      Text(
                        reqBy,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF673AB7),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Waktu Request:',
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                      Text(
                        _formatDate(data['requestDate'] as Timestamp?),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingPrefs) {
      return Scaffold(
        backgroundColor: const Color(0xFFFCF9FF),
        appBar: AppBar(
          title: const Text(
            'Riwayat Order',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF673AB7),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF673AB7)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Status & Riwayat Order',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: StreamBuilder<QuerySnapshot>(
            stream: _db.collection('part_orders').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFF673AB7)),
                );
              if (snapshot.hasError)
                return Center(child: Text('Error: ${snapshot.error}'));
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                return const Center(
                  child: Text(
                    'Belum ada riwayat order. 📦',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                );

              bool isAdmin = _userRole.trim().toLowerCase().contains('admin');
              List<DocumentSnapshot> filteredDocs = snapshot.data!.docs;

              if (!isAdmin) {
                filteredDocs = filteredDocs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  String requestedBy = data['requestedBy'] ?? '';
                  return requestedBy.trim().toLowerCase() ==
                      _userName.trim().toLowerCase();
                }).toList();
              }

              // Urutin berdasarkan tanggal terbaru dulu biar yang terbaru selalu di atas
              filteredDocs.sort((a, b) {
                final dataA = a.data() as Map<String, dynamic>;
                final dataB = b.data() as Map<String, dynamic>;
                Timestamp tA =
                    dataA['requestDate'] as Timestamp? ?? Timestamp.now();
                Timestamp tB =
                    dataB['requestDate'] as Timestamp? ?? Timestamp.now();
                return tB.compareTo(tA);
              });

              if (filteredDocs.isEmpty)
                return const Center(
                  child: Text(
                    'Lu belum pernah nge-order barang apapun. 😅',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                );

              // =================================================================
              // LOGIKA MAP/FOLDER: Kelompokin data berdasarkan statusnya!
              // =================================================================
              Map<String, List<DocumentSnapshot>> groupedDocs = {
                'PURCHASE_REQUEST & PENDING': [],
                'APPROVED': [],
                'SHIPPED': [],
                'COMPLETED': [],
                'REJECTED': [],
                'LAINNYA': [],
              };

              for (var doc in filteredDocs) {
                String status =
                    ((doc.data() as Map<String, dynamic>)['status'] ?? '')
                        .toString()
                        .toUpperCase();
                if (status == 'PURCHASE_REQUEST' || status == 'PENDING') {
                  groupedDocs['PURCHASE_REQUEST & PENDING']!.add(doc);
                } else if (status == 'APPROVED') {
                  groupedDocs['APPROVED']!.add(doc);
                } else if (status == 'SHIPPED' || status == 'DIKIRIM') {
                  groupedDocs['SHIPPED']!.add(doc);
                } else if (status == 'COMPLETED' || status == 'SELESAI') {
                  groupedDocs['COMPLETED']!.add(doc);
                } else if (status == 'REJECTED' || status == 'DITOLAK') {
                  groupedDocs['REJECTED']!.add(doc);
                } else {
                  groupedDocs['LAINNYA']!.add(doc);
                }
              }

              // Urutan tampil foldernya dari atas ke bawah
              List<String> folderOrder = [
                'PURCHASE_REQUEST & PENDING',
                'APPROVED',
                'SHIPPED',
                'COMPLETED',
                'REJECTED',
                'LAINNYA',
              ];

              return ListView(
                padding: const EdgeInsets.all(16),
                physics: const BouncingScrollPhysics(),
                children: folderOrder.map((folderName) {
                  List<DocumentSnapshot> docsInFolder =
                      groupedDocs[folderName]!;

                  // Kalo foldernya kosong, jangan ditampilin (Hide otomatis)
                  if (docsInFolder.isEmpty) return const SizedBox.shrink();

                  // Ambil warna tema folder berdasarkan nama foldernya
                  Color folderColor = _getStatusColor(
                    folderName.split(' ').first,
                  );

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: folderColor.withOpacity(0.5),
                        width: 1.5,
                      ),
                    ),
                    clipBehavior:
                        Clip.antiAlias, // Biar background foldernya rapi
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                      ), // Ngilangin garis jelek bawaan Flutter
                      child: ExpansionTile(
                        // Folder yang statusnya masih gantung otomatis kebuka (Unhide) pas layarnya dibuka
                        initiallyExpanded:
                            folderName == 'PURCHASE_REQUEST & PENDING' ||
                            folderName == 'APPROVED' ||
                            folderName == 'SHIPPED',
                        backgroundColor: folderColor.withOpacity(0.03),
                        collapsedBackgroundColor: folderColor.withOpacity(0.05),
                        iconColor: folderColor,
                        collapsedIconColor: folderColor,
                        title: Row(
                          children: [
                            Icon(Icons.folder_open_rounded, color: folderColor),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                folderName,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: folderColor.withOpacity(0.9),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: folderColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${docsInFolder.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Isi daleman foldernya (Kartu-kartu orderan)
                        children: docsInFolder
                            .map((doc) => _buildOrderCard(doc, isAdmin))
                            .toList(),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ),
      ),
    );
  }
}
