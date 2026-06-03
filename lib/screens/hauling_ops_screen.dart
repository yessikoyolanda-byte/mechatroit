import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';

import 'performance_dashboard_screen.dart';
import 'hauling_trips_screen.dart';
import 'unit_history_screen.dart';

// =======================================================
// IMPORT DUA LAYAR SAKTI KITA UDAH DIBUKA!
// =======================================================
import 'master_rute_screen.dart';
import 'tracking_hauling_screen.dart';

class HaulingOpsScreen extends StatefulWidget {
  const HaulingOpsScreen({super.key});

  @override
  State<HaulingOpsScreen> createState() => _HaulingOpsScreenState();
}

class _HaulingOpsScreenState extends State<HaulingOpsScreen> {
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

  Widget _buildShimmerLoading() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              for (int i = 0; i < 5; i++) ...[
                Shimmer.fromColors(
                  baseColor: Colors.grey.shade300,
                  highlightColor: Colors.grey.shade100,
                  child: Container(
                    height: 90,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumMenuCard(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF673AB7).withOpacity(0.15),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: const Color(0xFF673AB7).withOpacity(0.1),
          highlightColor: const Color(0xFF673AB7).withOpacity(0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF673AB7).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: const Color(0xFF673AB7), size: 32),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF333333),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ],
            ),
          ),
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
        title: const Text('Hauling Operations', style: TextStyle(fontSize: 20)),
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
                          const SizedBox(height: 10),

                          if (_hasAccess('Hauling Trips'))
                            _buildPremiumMenuCard(
                              context,
                              'Hauling Trips',
                              Icons.local_shipping_rounded,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const HaulingTripsScreen(),
                                ),
                              ),
                            ),

                          if (_hasAccess('Performance Dashboard'))
                            _buildPremiumMenuCard(
                              context,
                              'Performance Dashboard',
                              Icons.dashboard_rounded,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const PerformanceDashboardScreen(),
                                ),
                              ),
                            ),

                          if (_hasAccess('Unit History'))
                            _buildPremiumMenuCard(
                              context,
                              'Unit History',
                              Icons.history_rounded,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const UnitHistoryScreen(),
                                ),
                              ),
                            ),

                          // =======================================================
                          // NAVIGASI TOMBOLNYA UDAH KITA AKTIFIN 100%!
                          // =======================================================
                          if (_hasAccess('Master Rute Checkpoint'))
                            _buildPremiumMenuCard(
                              context,
                              'Master Rute Checkpoint',
                              Icons.route_rounded,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const MasterRuteScreen(),
                                ),
                              ),
                            ),

                          if (_hasAccess('Tracking Hauling'))
                            _buildPremiumMenuCard(
                              context,
                              'Tracking Hauling',
                              Icons.track_changes_rounded,
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const TrackingHaulingScreen(),
                                ),
                              ),
                            ),

                          if (!_hasAccess('Hauling Trips') &&
                              !_hasAccess('Performance Dashboard') &&
                              !_hasAccess('Unit History') &&
                              !_hasAccess('Master Rute Checkpoint') &&
                              !_hasAccess('Tracking Hauling'))
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(40.0),
                                child: Text(
                                  'Anda tidak memiliki akses ke menu ini.',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontStyle: FontStyle.italic,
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
            ),
    );
  }
}
