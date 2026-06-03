import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shimmer/shimmer.dart';

class CoalStockScreen extends StatefulWidget {
  const CoalStockScreen({super.key});

  @override
  State<CoalStockScreen> createState() => _CoalStockScreenState();
}

class _CoalStockScreenState extends State<CoalStockScreen> {
  List<List<String>> _data = [];
  bool _isLoading = true;
  String _errorMsg = '';

  @override
  void initState() {
    super.initState();
    _fetchCoalStock();
  }

  // Parser CSV Manual Kelas Dewa (Biar ga perlu nambah package CSV)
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
            csvString[i + 1] == '\n') {
          i++;
        }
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

  Future<void> _fetchCoalStock() async {
    // URL SAKTI Google Visualization API (A42:D60)
    const String sheetId = '11h4bzj2BDv_vY9-PdpX6uBdMDsOmaUYYn7eEz8mr6IM';
    const String sheetName = 'REPORT';
    const String range = 'A42:D60';
    final url = Uri.parse(
      'https://docs.google.com/spreadsheets/d/$sheetId/gviz/tq?tqx=out:csv&sheet=$sheetName&range=$range',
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
    return Scaffold(
      backgroundColor: const Color(0xFFFCF9FF),
      appBar: AppBar(
        title: const Text(
          'Coal Stock Report',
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
                          'Stock Batubara Aktual',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF333333),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Data ditarik live secara otomatis dari Spreadsheet PC01.',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                        const SizedBox(height: 20),

                        Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                headingRowColor: MaterialStateProperty.all(
                                  const Color(0xFFF3E5F5),
                                ),
                                dataRowColor: MaterialStateProperty.all(
                                  Colors.white,
                                ),
                                columns: const [
                                  DataColumn(
                                    label: Text(
                                      'CLASS',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  DataColumn(
                                    label: Text(
                                      'COAL',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  DataColumn(
                                    label: Text(
                                      'VOLUME (MT)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  DataColumn(
                                    label: Text(
                                      'TOTAL',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                                rows: _data
                                    .where(
                                      (row) =>
                                          row.isNotEmpty &&
                                          row.any((cell) => cell.isNotEmpty),
                                    )
                                    .map((row) {
                                      // Amankan index array kalau barisnya kurang dari 4 kolom
                                      String col1 = row.isNotEmpty
                                          ? row[0]
                                          : '';
                                      String col2 = row.length > 1
                                          ? row[1]
                                          : '';
                                      String col3 = row.length > 2
                                          ? row[2]
                                          : '';
                                      String col4 = row.length > 3
                                          ? row[3]
                                          : '';

                                      bool isTotalRow =
                                          col1.toLowerCase().contains(
                                            'total',
                                          ) ||
                                          col2.toLowerCase().contains('total');

                                      return DataRow(
                                        color: isTotalRow
                                            ? MaterialStateProperty.all(
                                                Colors.orange.shade50,
                                              )
                                            : null,
                                        cells: [
                                          DataCell(
                                            Text(
                                              col1,
                                              style: TextStyle(
                                                fontWeight: isTotalRow
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              col2,
                                              style: TextStyle(
                                                fontWeight: isTotalRow
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              col3,
                                              style: TextStyle(
                                                fontWeight: isTotalRow
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                                color: const Color(0xFF673AB7),
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              col4,
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.green.shade700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    })
                                    .toList(),
                              ),
                            ),
                          ),
                        ),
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
          for (int i = 0; i < 6; i++)
            Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
