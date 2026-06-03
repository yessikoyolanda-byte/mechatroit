import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart'; // <-- IMPORT SHIMMER MAHAL
import 'masuk_sparepart_screen.dart';
import 'keluar_sparepart_screen.dart';
import 'sparepart_list_screen.dart';
import 'stock_opname_screen.dart';

class PlantMaintenanceScreen extends StatefulWidget {
  const PlantMaintenanceScreen({super.key});

  @override
  State<PlantMaintenanceScreen> createState() => _PlantMaintenanceScreenState();
}

class _PlantMaintenanceScreenState extends State<PlantMaintenanceScreen> {
  List<String> _allowedMenus = [];
  String _userRole = 'user';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    // Delay elegan buat nampilin efek Shimmer
    await Future.delayed(const Duration(milliseconds: 500));

    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _allowedMenus = prefs.getStringList('allowed_menus') ?? [];
        _userRole = prefs.getString('user_role') ?? 'user';
        _isLoading = false;
      });
    }
  }

  bool _hasAccess(String menu) {
    return _userRole == 'admin' || _allowedMenus.contains(menu);
  }

  // =================================================================
  // EFEK LOADING SULTAN (SHIMMER)
  // =================================================================
  Widget _buildShimmerLoading() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 180,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  margin: const EdgeInsets.only(bottom: 20),
                ),
                for (int i = 0; i < 4; i++)
                  Container(
                    width: double.infinity,
                    height: 80,
                    margin: const EdgeInsets.only(bottom: 16),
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

  // =================================================================
  // TOMBOL SUB-MENU PREMIUM (KARTU PUTIH BAYANGAN)
  // =================================================================
  Widget _buildPremiumMenuCard(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF673AB7).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: const Color(0xFF673AB7), size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 10.0, bottom: 20.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool showWarehouse =
        _hasAccess('Masuk Sparepart (Plant)') ||
        _hasAccess('Keluar Sparepart (Plant)') ||
        _hasAccess('Daftar Sparepart (Plant)') ||
        _hasAccess('Stock Opname (Plant)');

    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF673AB7),
        foregroundColor: Colors.white,
        title: const Text(
          'Plant & Maintenance',
          style: TextStyle(fontSize: 20),
        ),
        elevation: 0,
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
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showWarehouse) ...[
                            _buildSectionTitle('Plant - Warehouse'),

                            if (_hasAccess('Masuk Sparepart (Plant)'))
                              _buildPremiumMenuCard(
                                context,
                                'Masuk Sparepart',
                                Icons.file_download_rounded,
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const MasukSparepartScreen(),
                                  ),
                                ),
                              ),

                            if (_hasAccess('Keluar Sparepart (Plant)'))
                              _buildPremiumMenuCard(
                                context,
                                'Keluar Sparepart',
                                Icons.file_upload_rounded,
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const KeluarSparepartScreen(),
                                  ),
                                ),
                              ),

                            if (_hasAccess('Daftar Sparepart (Plant)'))
                              _buildPremiumMenuCard(
                                context,
                                'Daftar Sparepart',
                                Icons.inventory_2_rounded,
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const SparepartListScreen(),
                                  ),
                                ),
                              ),

                            if (_hasAccess('Stock Opname (Plant)'))
                              _buildPremiumMenuCard(
                                context,
                                'Stock Opname',
                                Icons.fact_check_rounded,
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const StockOpnameScreen(),
                                  ),
                                ),
                              ),
                          ],

                          if (!showWarehouse)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.only(top: 40),
                                child: Text(
                                  'Anda tidak memiliki akses ke menu ini.',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ),

                          const SizedBox(height: 50),

                          // ==========================================
                          // WATERMARK MAHAL YESSIKO
                          // ==========================================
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
