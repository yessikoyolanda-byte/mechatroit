import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
// ==========================================================
// IMPORT MESIN PEMBUKA LINK BROWSER KITA!
// ==========================================================
import 'package:url_launcher/url_launcher.dart';

import 'coal_stock_screen.dart';
import 'barging_activities_screen.dart';

import 'sparepart_list_screen.dart';
import 'masuk_sparepart_screen.dart';
import 'keluar_sparepart_screen.dart';
import 'stock_opname_screen.dart';
import 'sparepart_history_screen.dart';
import 'tambah_sparepart_screen.dart';
import 'print_label_screen.dart';

import 'tool_list_screen.dart';
import 'tambah_tool_screen.dart';
import 'pinjam_tool_screen.dart';
import 'kembali_tool_screen.dart';
import 'laporan_rusak_screen.dart';
import 'corrective_action_screen.dart';
import 'order_sparepart_screen.dart';
import 'checklist_screen.dart';
import 'maintenance_summary_screen.dart';
import 'checklist_management_screen.dart';

class PortShippingScreen extends StatefulWidget {
  const PortShippingScreen({super.key});

  @override
  State<PortShippingScreen> createState() => _PortShippingScreenState();
}

class _PortShippingScreenState extends State<PortShippingScreen> {
  List<String> _allowedMenus = [];
  String _userRole = 'user';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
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
  // FUNGSI BARU: NGELEMPAR USER KE BROWSER BUAT BUKA GOOGLE FORM
  // =================================================================
  Future<void> _bukaLinkGForm(String url) async {
    final Uri uri = Uri.parse(url);
    // Pake mode externalApplication biar dipaksa buka di Chrome/Safari
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal membuka link browser!'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildShimmerLoading() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 24.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 150,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                ),
                for (int i = 0; i < 4; i++)
                  Container(
                    width: double.infinity,
                    height: 60,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                const SizedBox(height: 24),
                Container(
                  width: 120,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  margin: const EdgeInsets.only(bottom: 16),
                ),
                for (int i = 0; i < 3; i++)
                  Container(
                    width: double.infinity,
                    height: 60,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubMenuButton(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, color: Colors.black87, size: 24),
          label: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFF8F0FA),
            foregroundColor: Colors.black87,
            elevation: 0,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: Colors.grey.shade300, width: 1),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0, bottom: 12.0),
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
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF673AB7),
        foregroundColor: Colors.white,
        title: const Text('Port & Shipping', style: TextStyle(fontSize: 20)),
        elevation: 0,
      ),
      body: _isLoading
          ? _buildShimmerLoading()
          : _buildMainMenuContent(context),
    );
  }

  Widget _buildMainMenuContent(BuildContext context) {
    bool showMonitoring =
        _hasAccess('Data Stock Batubara') || _hasAccess('Kegiatan Barging');

    bool showMaintenance =
        _hasAccess('Checklist') ||
        _hasAccess('Corrective Action') ||
        _hasAccess('Order Sparepart') ||
        _hasAccess('Maintenance Summary') ||
        _hasAccess('Checklist Management');

    bool showWarehouse =
        _hasAccess('Tambah Sparepart') ||
        _hasAccess('Masuk Sparepart') ||
        _hasAccess('Keluar Sparepart') ||
        _hasAccess('Daftar Sparepart') ||
        _hasAccess('Riwayat Pergerakan') ||
        _hasAccess('Stock Opname');

    bool showToolkeeper =
        _hasAccess('Daftar Tools Baru') ||
        _hasAccess('Daftar Tools') ||
        _hasAccess('Pinjam Tools') ||
        _hasAccess('Kembali Tools') ||
        _hasAccess('Laporan Tools Rusak');

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showMonitoring) ...[
                  _buildSectionTitle('Monitoring & Operations'),
                  if (_hasAccess('Data Stock Batubara'))
                    _buildSubMenuButton(
                      context,
                      'Data Stock Batubara',
                      Icons.inventory_2_rounded,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CoalStockScreen(),
                        ),
                      ),
                    ),
                  if (_hasAccess('Kegiatan Barging'))
                    _buildSubMenuButton(
                      context,
                      'Kegiatan Barging',
                      Icons.directions_boat_filled_rounded,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BargingActivitiesScreen(),
                        ),
                      ),
                    ),

                  // ========================================================
                  // 2 MENU BARU: GOOGLE FORMS (Masuk di section Monitoring)
                  // ========================================================
                  _buildSubMenuButton(
                    context,
                    'Buat Surat Jalan DT',
                    Icons.assignment_add,
                    () => _bukaLinkGForm('https://forms.gle/gSC6jRj4e6fYFvgf6'),
                  ),
                  _buildSubMenuButton(
                    context,
                    'Input Operasional Port BP',
                    Icons.assignment_turned_in_rounded,
                    () => _bukaLinkGForm('https://forms.gle/B1rnor6Y6bqBThdT7'),
                  ),
                ],

                if (showMaintenance) ...[
                  _buildSectionTitle('Maintenance'),
                  if (_hasAccess('Checklist'))
                    _buildSubMenuButton(
                      context,
                      'Checklist',
                      Icons.playlist_add_check,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChecklistScreen(),
                        ),
                      ),
                    ),
                  if (_hasAccess('Corrective Action'))
                    _buildSubMenuButton(
                      context,
                      'Corrective Action',
                      Icons.arrow_back,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CorrectiveActionScreen(),
                        ),
                      ),
                    ),
                  if (_hasAccess('Order Sparepart'))
                    _buildSubMenuButton(
                      context,
                      'Order Sparepart',
                      Icons.receipt_long,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const OrderSparepartScreen(),
                        ),
                      ),
                    ),
                  if (_hasAccess('Maintenance Summary'))
                    _buildSubMenuButton(
                      context,
                      'Maintenance Summary',
                      Icons.bar_chart,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const MaintenanceSummaryScreen(),
                        ),
                      ),
                    ),
                  if (_hasAccess('Checklist Management'))
                    _buildSubMenuButton(
                      context,
                      'Checklist Management',
                      Icons.star,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const ChecklistManagementScreen(),
                        ),
                      ),
                    ),
                ],

                if (showWarehouse) ...[
                  _buildSectionTitle('Warehouse'),

                  if (_hasAccess('Tambah Sparepart'))
                    _buildSubMenuButton(
                      context,
                      'Tambah Sparepart',
                      Icons.add_box_rounded,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TambahSparepartScreen(),
                        ),
                      ),
                    ),

                  if (_hasAccess('Masuk Sparepart'))
                    _buildSubMenuButton(
                      context,
                      'Masuk Sparepart',
                      Icons.file_download,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MasukSparepartScreen(),
                        ),
                      ),
                    ),

                  if (_hasAccess('Keluar Sparepart'))
                    _buildSubMenuButton(
                      context,
                      'Keluar Sparepart',
                      Icons.file_upload,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const KeluarSparepartScreen(),
                        ),
                      ),
                    ),

                  if (_hasAccess('Daftar Sparepart')) ...[
                    _buildSubMenuButton(
                      context,
                      'Daftar Sparepart',
                      Icons.menu,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SparepartListScreen(),
                        ),
                      ),
                    ),

                    _buildSubMenuButton(
                      context,
                      'Print Label Sparepart',
                      Icons.qr_code_2_rounded,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PrintLabelScreen(),
                        ),
                      ),
                    ),
                  ],

                  if (_hasAccess('Riwayat Pergerakan'))
                    _buildSubMenuButton(
                      context,
                      'Riwayat Pergerakan',
                      Icons.manage_search_rounded,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SparepartHistoryScreen(),
                        ),
                      ),
                    ),

                  if (_hasAccess('Stock Opname'))
                    _buildSubMenuButton(
                      context,
                      'Stock Opname',
                      Icons.fact_check,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StockOpnameScreen(),
                        ),
                      ),
                    ),
                ],

                if (showToolkeeper) ...[
                  _buildSectionTitle('Toolkeeper'),
                  if (_hasAccess('Daftar Tools Baru'))
                    _buildSubMenuButton(
                      context,
                      'Daftar Tools Baru',
                      Icons.add,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TambahToolScreen(),
                        ),
                      ),
                    ),
                  if (_hasAccess('Daftar Tools'))
                    _buildSubMenuButton(
                      context,
                      'Daftar Tools',
                      Icons.menu,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ToolListScreen(),
                        ),
                      ),
                    ),
                  if (_hasAccess('Pinjam Tools'))
                    _buildSubMenuButton(
                      context,
                      'Pinjam Tools',
                      Icons.outbox,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PinjamToolScreen(),
                        ),
                      ),
                    ),
                  if (_hasAccess('Kembali Tools'))
                    _buildSubMenuButton(
                      context,
                      'Kembali Tools',
                      Icons.move_to_inbox,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const KembaliToolScreen(),
                        ),
                      ),
                    ),
                  if (_hasAccess('Laporan Tools Rusak'))
                    _buildSubMenuButton(
                      context,
                      'Laporan Tools Rusak',
                      Icons.handyman,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LaporanRusakScreen(),
                        ),
                      ),
                    ),
                ],

                if (!showMonitoring &&
                    !showMaintenance &&
                    !showWarehouse &&
                    !showToolkeeper)
                  const Padding(
                    padding: EdgeInsets.only(top: 40.0),
                    child: Center(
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
                          Icon(Icons.code, size: 14, color: Colors.black38),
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
    );
  }
}
