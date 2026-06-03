import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shimmer/shimmer.dart';

class BargingActivitiesScreen extends StatefulWidget {
  const BargingActivitiesScreen({super.key});

  @override
  State<BargingActivitiesScreen> createState() =>
      _BargingActivitiesScreenState();
}

class _BargingActivitiesScreenState extends State<BargingActivitiesScreen> {
  List<List<String>> _data = [];
  bool _isLoading = true;
  String _errorMsg = '';

  @override
  void initState() {
    super.initState();
    _fetchBargingData();
  }

  List<List<String>> _parseCsv(String csvString) {
    List<List<String>> rows = [];
    bool inQuotes = false;
    String currentField = '';
    List<String> currentRow = [];

    for (int i = 0; i < csvString.length; i++) {
      String char = csvString[i];
      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (char == ',' && !inQuotes) {
        currentRow.add(currentField.trim());
        currentField = '';
      } else if ((char == '\n' || char == '\r') && !inQuotes) {
        if (char == '\r' &&
            i + 1 < csvString.length &&
            csvString[i + 1] == '\n')
          i++;
        currentRow.add(currentField.trim());
        rows.add(currentRow);
        currentRow = [];
        currentField = '';
      } else {
        currentField += char;
      }
    }
    if (currentRow.isNotEmpty || currentField.isNotEmpty) {
      currentRow.add(currentField.trim());
      rows.add(currentRow);
    }
    return rows;
  }

  Future<void> _fetchBargingData() async {
    // URL SAKTI Google Visualization API (A6:G1000)
    const String sheetId = '1UJt6ptHsHBHCBJkqpOCEF0Ub5yd200gF0pdCccW9P8g';
    const String sheetName = 'BLC BARGING';
    // Kita ambil sampe kolom G biar dapet "COAL TYPE" nya sekalian
    const String range = 'A6:G1000';
    final url = Uri.parse(
      'https://docs.google.com/spreadsheets/d/$sheetId/gviz/tq?tqx=out:csv&sheet=${Uri.encodeComponent(sheetName)}&range=$range',
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final parsedData = _parseCsv(response.body);
        setState(() {
          _data = parsedData;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMsg = 'Gagal narik data. Status: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMsg = 'Error jaringan: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Kita filter data yang kosong (Biar sisa baris 131 sampe bawah yang kosong ga ikut ke-render)
    List<List<String>> validData = _data.where((row) {
      if (row.length < 2) return false;
      // Index 1 adalah kolom B (NAME OF TB & BG). Kalau kosong, buang.
      return row[1].isNotEmpty && row[1] != 'NAME OF TB & BG';
    }).toList();

    // Urutkan dari yang terbaru (asumsi baris paling bawah adalah yang paling baru)
    validData = validData.reversed.toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Barging Activities',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: _isLoading
          ? _buildLoading()
          : _errorMsg.isNotEmpty
          ? Center(
              child: Text(_errorMsg, style: const TextStyle(color: Colors.red)),
            )
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Log Loading Tongkang',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total ${validData.length} aktivitas terekam dari Spreadsheet.',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 20),

                        if (validData.isEmpty)
                          const Center(
                            child: Text(
                              'Data Barging Kosong!',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),

                        ...validData.map((row) {
                          // Mapping Kolom Excel ke UI:
                          // 0: NO, 1: NAME OF TB & BG, 2: DATE LOADING, 3: DATE COMPLETED, 4: TONASE, 5: NOTES, 6: COAL TYPE
                          String tbBgName = row.length > 1 ? row[1] : '-';
                          String dateLoad = row.length > 2 ? row[2] : '-';
                          String dateComp = row.length > 3 ? row[3] : '-';
                          String tonase = row.length > 4 ? row[4] : '0';
                          String notes = row.length > 5 ? row[5] : '';
                          String coalType = row.length > 6 ? row[6] : '-';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: Colors.grey.shade300),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFF00897B,
                                              ).withOpacity(0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons
                                                  .directions_boat_filled_rounded,
                                              color: Color(0xFF00897B),
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                tbBgName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                coalType,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          const Text(
                                            'Tonase',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey,
                                            ),
                                          ),
                                          Text(
                                            '$tonase MT',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: Color(0xFF673AB7),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  const Divider(
                                    height: 1,
                                    color: Colors.black12,
                                  ),
                                  const SizedBox(height: 16),

                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Mulai Loading',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              dateLoad,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        color: Colors.grey,
                                        size: 20,
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            const Text(
                                              'Selesai Loading',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              dateComp,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color: Color(0xFF00897B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),

                                  if (notes.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Notes: $notes',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade700,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          for (int i = 0; i < 4; i++)
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                height: 140,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
