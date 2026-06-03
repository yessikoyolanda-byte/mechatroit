import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final TextEditingController _emailController = TextEditingController();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _isLoading = false;

  List<String> _registeredEmails = [];

  final Map<String, String> _menuToDbKey = {
    // HAULING OPERATIONS
    'Hauling Trips': 'hauling_trips',
    'Performance Dashboard': 'performance_dashboard',
    'Unit History': 'unit_history',
    'Master Rute Checkpoint': 'master_rute_checkpoint', // <-- BARU
    'Tracking Hauling': 'tracking_hauling', // <-- BARU
    // MONITORING & OPERATIONS
    'Data Stock Batubara': 'data_stock_batubara',
    'Kegiatan Barging': 'kegiatan_barging',
    'Buat Surat Jalan DT': 'buat_surat_jalan_dt',
    'Input Operasional Port BP': 'input_operasional_port_bp',

    'Checklist': 'checklist',
    'Corrective Action': 'corrective_action',
    'Order Sparepart': 'order_sparepart',
    'Maintenance Summary': 'maintenance_summary',
    'Checklist Management': 'checklist_management',

    'Tambah Sparepart': 'tambah_sparepart',
    'Masuk Sparepart': 'masuk_sparepart',
    'Keluar Sparepart': 'keluar_sparepart',
    'Daftar Sparepart': 'daftar_sparepart',
    'Riwayat Pergerakan': 'riwayat_pergerakan',
    'Stock Opname': 'stock_opname',
    'Print Label Sparepart': 'print_label_sparepart',

    'Daftar Tools': 'daftar_tools',
    'Pinjam Tools': 'pinjam_tools',
    'Kembali Tools': 'kembali_tools',
    'Laporan Tools Rusak': 'laporan_tools_rusak',
    'Daftar Tools Baru': 'daftar_tools_baru',

    'Masuk Sparepart (Plant)': 'masuk_sparepart_plant',
    'Keluar Sparepart (Plant)': 'keluar_sparepart_plant',
    'Daftar Sparepart (Plant)': 'daftar_sparepart_plant',
    'Stock Opname (Plant)': 'stock_opname_plant',
  };

  final Map<String, bool> _permissions = {};

  @override
  void initState() {
    super.initState();
    _menuToDbKey.keys.forEach((key) => _permissions[key] = false);
    _fetchRegisteredEmails();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _fetchRegisteredEmails() async {
    try {
      var snapshot = await _db.collection('user_roles').get();
      if (mounted) {
        setState(() {
          _registeredEmails = snapshot.docs.map((doc) => doc.id).toList();
        });
      }
    } catch (e) {
      debugPrint("Gagal narik daftar email: $e");
    }
  }

  Future<void> _loadUserData() async {
    final email = _emailController.text.trim().toLowerCase();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ketik atau pilih Email User dulu!')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      var doc = await _db.collection('user_roles').doc(email).get();

      setState(() {
        _permissions.updateAll((key, value) => false);

        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          Map<String, dynamic> accessRights = data['access_rights'] ?? {};

          _permissions.forEach((menuName, _) {
            String dbKey = _menuToDbKey[menuName]!;
            if (accessRights[dbKey] == true) {
              _permissions[menuName] = true;
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data User ditemukan & dimuat!'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'User belum terdaftar. Silakan atur hak akses baru untuk email ini.',
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _savePermissions() async {
    final email = _emailController.text.trim().toLowerCase();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email User tidak boleh kosong!')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      Map<String, bool> accessRightsToSave = {};
      _permissions.forEach((menuName, isAllowed) {
        String dbKey = _menuToDbKey[menuName]!;
        accessRightsToSave[dbKey] = isAllowed;
      });

      await _db.collection('user_roles').doc(email).set({
        'access_rights': accessRightsToSave,
      }, SetOptions(merge: true));

      if (mounted) {
        if (!_registeredEmails.contains(email)) {
          setState(() {
            _registeredEmails.add(email);
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hak Akses Berhasil Disimpan! 🚀'),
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
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildCheckboxItem(String title) {
    return CheckboxListTile(
      title: Text(title, style: const TextStyle(fontSize: 16)),
      value: _permissions[title],
      onChanged: (bool? value) {
        setState(() => _permissions[title] = value ?? false);
      },
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      dense: true,
      visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
    );
  }

  Widget _buildCategoryTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0, bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFF333333),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Kelola Hak Akses User',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        return DropdownMenu<String>(
                          controller: _emailController,
                          width: constraints.maxWidth,
                          enableFilter: true,
                          label: const Text('Email User'),
                          hintText: 'Pilih dari list atau ketik baru...',
                          textStyle: const TextStyle(fontSize: 16),
                          menuHeight: 300,
                          inputDecorationTheme: InputDecorationTheme(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          dropdownMenuEntries: _registeredEmails.map((email) {
                            return DropdownMenuEntry<String>(
                              value: email,
                              label: email,
                              leadingIcon: const Icon(
                                Icons.person,
                                color: Color(0xFF673AB7),
                              ),
                            );
                          }).toList(),
                          onSelected: (String? value) {
                            if (value != null && value.isNotEmpty) {
                              _loadUserData();
                            }
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      height: 45,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _loadUserData,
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
                                'Load User Data (Manual)',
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
              const Divider(thickness: 1, height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 10.0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Atur Hak Akses Menu:',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      _buildCategoryTitle('Hauling Operations'),
                      _buildCheckboxItem('Hauling Trips'),
                      _buildCheckboxItem('Performance Dashboard'),
                      _buildCheckboxItem('Unit History'),
                      // =======================================
                      // BARU: MASTER RUTE & TRACKING HAULING
                      // =======================================
                      _buildCheckboxItem('Master Rute Checkpoint'),
                      _buildCheckboxItem('Tracking Hauling'),

                      _buildCategoryTitle('Port & Shipping - Monitoring'),
                      _buildCheckboxItem('Data Stock Batubara'),
                      _buildCheckboxItem('Kegiatan Barging'),
                      _buildCheckboxItem('Buat Surat Jalan DT'),
                      _buildCheckboxItem('Input Operasional Port BP'),

                      _buildCategoryTitle('Port & Shipping - Maintenance'),
                      _buildCheckboxItem('Checklist'),
                      _buildCheckboxItem('Corrective Action'),
                      _buildCheckboxItem('Order Sparepart'),
                      _buildCheckboxItem('Maintenance Summary'),
                      _buildCheckboxItem('Checklist Management'),

                      _buildCategoryTitle('Port & Shipping - Warehouse'),
                      _buildCheckboxItem('Tambah Sparepart'),
                      _buildCheckboxItem('Masuk Sparepart'),
                      _buildCheckboxItem('Keluar Sparepart'),
                      _buildCheckboxItem('Daftar Sparepart'),
                      _buildCheckboxItem('Riwayat Pergerakan'),
                      _buildCheckboxItem('Stock Opname'),
                      _buildCheckboxItem('Print Label Sparepart'),

                      _buildCategoryTitle('Port & Shipping - Toolkeeper'),
                      _buildCheckboxItem('Daftar Tools'),
                      _buildCheckboxItem('Pinjam Tools'),
                      _buildCheckboxItem('Kembali Tools'),
                      _buildCheckboxItem('Laporan Tools Rusak'),
                      _buildCheckboxItem('Daftar Tools Baru'),

                      _buildCategoryTitle('Plant & Maintenance - Warehouse'),
                      _buildCheckboxItem('Masuk Sparepart (Plant)'),
                      _buildCheckboxItem('Keluar Sparepart (Plant)'),
                      _buildCheckboxItem('Daftar Sparepart (Plant)'),
                      _buildCheckboxItem('Stock Opname (Plant)'),

                      const SizedBox(height: 30),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _savePermissions,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF673AB7),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: const Text(
                            'Simpan Hak Akses',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
