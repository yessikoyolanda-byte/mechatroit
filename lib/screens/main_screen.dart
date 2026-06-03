import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';

import 'login_screen.dart';
import 'port_shipping_screen.dart';
import 'hauling_ops_screen.dart';
import 'plant_maintenance_screen.dart';
import 'user_management_screen.dart';

// ========================================================
// IMPORT LAYAR KHUSUS CHECKER KITA!
// ========================================================
import 'checker_scan_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  String _userName = 'Loading...';
  String _userRole = 'user';
  List<String> _allowedMenus = [];
  bool _isLoading = true;

  final Map<String, String> _menuToDbKey = {
    // HAULING
    'Hauling Trips': 'hauling_trips',
    'Performance Dashboard': 'performance_dashboard',
    'Unit History': 'unit_history',
    'Master Rute Checkpoint': 'master_rute_checkpoint',
    'Tracking Hauling': 'tracking_hauling',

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

  @override
  void initState() {
    super.initState();
    _loadUserPermissions();
  }

  Future<void> _loadUserPermissions() async {
    final prefs = await SharedPreferences.getInstance();
    String localName = prefs.getString('logged_in_user_name') ?? 'User';
    String localRole = prefs.getString('user_role') ?? 'user';

    // =================================================================
    // GERBANG RAHASIA: KALO DIA CHECKER, TENDANG LANGSUNG KE LAYAR SCAN!
    // =================================================================
    if (localRole == 'checker') {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const CheckerScanScreen()),
        );
        return; // Setop proses ngebaca menu admin!
      }
    }

    // Delay elegan buat nampilin efek Shimmer (kalau bukan checker)
    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      setState(() {
        _userName = localName;
        _userRole = localRole;
      });
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      try {
        var doc = await FirebaseFirestore.instance
            .collection('user_roles')
            .doc(user.email)
            .get();
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;

          if (mounted) {
            setState(() {
              _userName = data['name'] ?? localName;
              _userRole = data['role'] ?? localRole;

              Map<String, dynamic> accessRights = data['access_rights'] ?? {};
              List<String> allowedUI = [];

              _menuToDbKey.forEach((uiName, dbKey) {
                if (accessRights[dbKey] == true) {
                  allowedUI.add(uiName);
                }
              });
              _allowedMenus = allowedUI;
            });
          }

          await prefs.setStringList('allowed_menus', _allowedMenus);
          await prefs.setString('user_role', _userRole);
          await prefs.setString('logged_in_user_name', _userName);

          // Pengaman ganda: kalau tiba-tiba rolenya diubah jadi checker dari database pas lagi loading
          if (_userRole == 'checker' && mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const CheckerScanScreen(),
              ),
            );
            return;
          }
        }
      } catch (e) {
        debugPrint("Error fetching permissions: $e");
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  Widget _buildShimmerLoading() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 30.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 200,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  margin: const EdgeInsets.only(bottom: 40),
                ),
                for (int i = 0; i < 4; i++)
                  Container(
                    width: double.infinity,
                    height: 80,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLuxuriousMenuButton({
    required String title,
    required IconData icon,
    required Color bgColor,
    required VoidCallback onTap,
    bool isOutline = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20.0),
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: isOutline ? Colors.white : bgColor,
          foregroundColor: isOutline ? bgColor : Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
          elevation: isOutline ? 0 : 4,
          shadowColor: isOutline
              ? Colors.transparent
              : bgColor.withOpacity(0.5),
          side: isOutline
              ? BorderSide(color: bgColor.withOpacity(0.5), width: 2)
              : BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 28, color: isOutline ? bgColor : Colors.white),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: isOutline ? bgColor : Colors.white,
                ),
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 18,
              color: isOutline ? bgColor.withOpacity(0.5) : Colors.white70,
            ),
          ],
        ),
      ),
    );
  }

  bool _canShowHauling() => _allowedMenus.any(
    (menu) =>
        menu.contains('Hauling') ||
        menu == 'Performance Dashboard' ||
        menu == 'Unit History' ||
        menu == 'Master Rute Checkpoint' ||
        menu == 'Tracking Hauling',
  );

  bool _canShowPortAndShipping() => _allowedMenus.any(
    (menu) => [
      'Data Stock Batubara',
      'Kegiatan Barging',
      'Buat Surat Jalan DT',
      'Input Operasional Port BP',
      'Checklist',
      'Corrective Action',
      'Order Sparepart',
      'Maintenance Summary',
      'Checklist Management',
      'Tambah Sparepart',
      'Masuk Sparepart',
      'Keluar Sparepart',
      'Daftar Sparepart',
      'Riwayat Pergerakan',
      'Stock Opname',
      'Print Label Sparepart',
      'Daftar Tools',
      'Pinjam Tools',
      'Kembali Tools',
      'Laporan Tools Rusak',
      'Daftar Tools Baru',
    ].contains(menu),
  );

  bool _canShowPlantAndMaintenance() =>
      _allowedMenus.any((menu) => menu.contains('(Plant)'));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 0,
      ),
      body: _isLoading
          ? _buildShimmerLoading()
          : SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 20.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 20),
                          const Text(
                            'Welcome back,',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _userName,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF333333),
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 40),

                          if (_userRole == 'admin' || _canShowHauling())
                            _buildLuxuriousMenuButton(
                              title: 'Hauling Operations',
                              icon: Icons.local_shipping_rounded,
                              bgColor: const Color(0xFF673AB7),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const HaulingOpsScreen(),
                                ),
                              ),
                            ),

                          if (_userRole == 'admin' || _canShowPortAndShipping())
                            _buildLuxuriousMenuButton(
                              title: 'Port & Shipping',
                              icon: Icons.directions_boat_rounded,
                              bgColor: const Color(0xFF673AB7),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const PortShippingScreen(),
                                ),
                              ),
                            ),

                          if (_userRole == 'admin' ||
                              _canShowPlantAndMaintenance())
                            _buildLuxuriousMenuButton(
                              title: 'Plant & Maintenance',
                              icon: Icons.precision_manufacturing_rounded,
                              bgColor: const Color(0xFF673AB7),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const PlantMaintenanceScreen(),
                                ),
                              ),
                            ),

                          if (_userRole == 'admin') ...[
                            const SizedBox(height: 10),
                            _buildLuxuriousMenuButton(
                              title: 'Kelola Hak Akses',
                              icon: Icons.manage_accounts_rounded,
                              bgColor: const Color(0xFF00897B),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const UserManagementScreen(),
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 20),
                          _buildLuxuriousMenuButton(
                            title: 'Logout',
                            icon: Icons.logout_rounded,
                            bgColor: const Color(0xFFE53935),
                            isOutline: true,
                            onTap: _logout,
                          ),

                          const SizedBox(height: 50),
                          const Divider(color: Colors.black12),
                          const SizedBox(height: 16),
                          Center(
                            child: Column(
                              children: [
                                const Text(
                                  'MechaTroIT Enterprise v1.0.0',
                                  style: TextStyle(
                                    color: Colors.black54,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(
                                      Icons.code,
                                      size: 14,
                                      color: Colors.black38,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Architected & Engineered by Yessiko',
                                      style: TextStyle(
                                        color: Colors.black38,
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
