import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

class SparepartHistoryScreen extends StatefulWidget {
  const SparepartHistoryScreen({super.key});

  @override
  State<SparepartHistoryScreen> createState() => _SparepartHistoryScreenState();
}

class _SparepartHistoryScreenState extends State<SparepartHistoryScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _filterType = 'ALL';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return '-';
    DateTime date = timestamp.toDate();
    return DateFormat('dd MMM yyyy, HH:mm').format(date);
  }

  Widget _buildFilterChip(String title, String type, Color activeColor) {
    bool isActive = _filterType == type;
    return InkWell(
      onTap: () => setState(() => _filterType = type),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? activeColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? activeColor.withOpacity(0.5)
                : Colors.grey.shade300,
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey.shade700,
            fontWeight: FontWeight.bold,
            fontSize: 12,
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
        title: const Text(
          'Riwayat Pergerakan Sparepart',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- AREA PENCARIAN & FILTER ---
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value),
                      decoration: InputDecoration(
                        hintText: 'Cari nama barang atau user...',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.grey,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.clear,
                                  color: Colors.grey,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF673AB7),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _buildFilterChip(
                            'Semua Transaksi',
                            'ALL',
                            const Color(0xFF673AB7),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            'Barang Masuk (IN)',
                            'IN',
                            const Color(0xFF4CAF50),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            'Barang Keluar (OUT)',
                            'OUT',
                            const Color(0xFFE53935),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // --- AREA LIST RIWAYAT ---
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _db
                      .collection('sparepart_transactions')
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: 5,
                        itemBuilder: (context, index) => Shimmer.fromColors(
                          baseColor: Colors.grey.shade300,
                          highlightColor: Colors.grey.shade100,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      );
                    }
                    if (snapshot.hasError)
                      return Center(child: Text('Error: ${snapshot.error}'));

                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.history_toggle_off_rounded,
                              size: 80,
                              color: Colors.black12,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Belum ada riwayat pergerakan barang.',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // =========================================================
                    // FILTER PAKAI NAMA KOLOM ASLI (TAMBAH userName)
                    // =========================================================
                    final filteredDocs = docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;

                      final itemName =
                          (data['sparepartName'] ??
                                  data['itemName'] ??
                                  data['nama_barang'] ??
                                  '')
                              .toString()
                              .toLowerCase();

                      // INI KUNCINYA BRO: Nambahin userName (N gede)
                      final user =
                          (data['userName'] ??
                                  data['username'] ??
                                  data['user'] ??
                                  data['pengguna'] ??
                                  data['petugas'] ??
                                  data['admin'] ??
                                  '')
                              .toString()
                              .toLowerCase();

                      final type = (data['type'] ?? '')
                          .toString()
                          .toUpperCase();

                      bool matchesSearch =
                          itemName.contains(_searchQuery.toLowerCase()) ||
                          user.contains(_searchQuery.toLowerCase());
                      bool matchesType =
                          _filterType == 'ALL' || type == _filterType;

                      return matchesSearch && matchesType;
                    }).toList();

                    if (filteredDocs.isEmpty) {
                      return const Center(
                        child: Text(
                          'Data tidak ditemukan.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      physics: const BouncingScrollPhysics(),
                      itemCount: filteredDocs.length,
                      itemBuilder: (context, index) {
                        final data =
                            filteredDocs[index].data() as Map<String, dynamic>;

                        String rawType = (data['type'] ?? 'IN')
                            .toString()
                            .toUpperCase();
                        bool isMasuk =
                            rawType == 'IN' ||
                            rawType == 'MASUK' ||
                            rawType == 'ADD';

                        Color typeColor = isMasuk
                            ? const Color(0xFF4CAF50)
                            : const Color(0xFFE53935);
                        IconData typeIcon = isMasuk
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded;
                        String sign = isMasuk ? '+' : '-';

                        // =========================================================
                        // TAMPILAN PAKAI JARING PENANGKAP (TAMBAH userName)
                        // =========================================================
                        String itemName =
                            (data['sparepartName'] ??
                                    data['itemName'] ??
                                    data['nama_barang'] ??
                                    data['nama'] ??
                                    'Unknown Item')
                                .toString();

                        // Deteksi User (Tambah userName)
                        String user =
                            (data['userName'] ??
                                    data['username'] ??
                                    data['user'] ??
                                    data['pengguna'] ??
                                    data['petugas'] ??
                                    data['admin'] ??
                                    data['operator'] ??
                                    'Unknown User')
                                .toString();

                        String notes =
                            (data['notes'] ??
                                    data['catatan'] ??
                                    data['keterangan'] ??
                                    '')
                                .toString();

                        var rawQty =
                            data['quantity'] ??
                            data['qty'] ??
                            data['jumlah'] ??
                            0;
                        int qty = int.tryParse(rawQty.toString()) ?? 0;

                        // Peringatan merah tetep gue nyalain buat jaga-jaga kalau ada data aneh lagi
                        String debugData = user == 'Unknown User'
                            ? '\nDATA DB ASLI LU:\n$data'
                            : '';

                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Icon IN / OUT
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: typeColor.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    typeIcon,
                                    color: typeColor,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),

                                // Detail Barang & User
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        itemName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Color(0xFF333333),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.person,
                                            size: 14,
                                            color: Colors.grey,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            user,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: user == 'Unknown User'
                                                  ? Colors.red
                                                  : Colors.grey,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.access_time_rounded,
                                            size: 14,
                                            color: Colors.grey,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            _formatDate(
                                              data['timestamp'] as Timestamp?,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (notes.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.shade50,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(
                                              color: Colors.amber.shade200,
                                            ),
                                          ),
                                          child: Text(
                                            'Ket: $notes',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontStyle: FontStyle.italic,
                                              color: Colors.amber.shade900,
                                            ),
                                          ),
                                        ),
                                      ],
                                      // Munculin text merah debug kalau beneran KOSONG kolom username-nya di DB lu!
                                      if (debugData.isNotEmpty)
                                        Container(
                                          margin: const EdgeInsets.only(top: 8),
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade50,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: Colors.red.shade200,
                                            ),
                                          ),
                                          child: Text(
                                            debugData,
                                            style: const TextStyle(
                                              color: Colors.red,
                                              fontSize: 9,
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),

                                // Quantity Besar di Kanan
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'Qty',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      '$sign$qty',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 24,
                                        color: typeColor,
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
