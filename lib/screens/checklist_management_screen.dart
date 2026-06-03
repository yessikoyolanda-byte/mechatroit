import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ============================================================================
// LAYAR 1: DAFTAR MESIN / UNIT
// ============================================================================
class ChecklistManagementScreen extends StatefulWidget {
  const ChecklistManagementScreen({super.key});

  @override
  State<ChecklistManagementScreen> createState() =>
      _ChecklistManagementScreenState();
}

class _ChecklistManagementScreenState extends State<ChecklistManagementScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Modal Tambah Mesin Baru
  void _showAddMachineDialog() {
    final TextEditingController machineController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Tambah Mesin Baru',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: machineController,
          decoration: const InputDecoration(
            labelText: 'Nama Mesin (Cth: EXCA-02)',
            border: OutlineInputBorder(),
          ),
          textCapitalization: TextCapitalization.characters,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF673AB7),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              String machineName = machineController.text.trim().toUpperCase();
              if (machineName.isEmpty) return;

              // Bikin dokumen baru dengan array 'items' kosong
              await _db.collection('checklist_templates').doc(machineName).set({
                'items': [],
              });

              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  // Modal Hapus Mesin
  void _deleteMachine(String machineId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Hapus Mesin?'),
        content: Text(
          'Yakin mau menghapus mesin "$machineId" beserta semua checklist di dalamnya?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await _db
                  .collection('checklist_templates')
                  .doc(machineId)
                  .delete();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Hapus'),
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
        title: const Text(
          'Kelola Checklist Mesin',
          style: TextStyle(color: Colors.white, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: StreamBuilder<QuerySnapshot>(
            stream: _db.collection('checklist_templates').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFF673AB7)),
                );
              if (snapshot.hasError)
                return Center(child: Text('Error: ${snapshot.error}'));

              final machines = snapshot.data?.docs ?? [];
              if (machines.isEmpty)
                return const Center(child: Text('Belum ada data mesin.'));

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: machines.length,
                itemBuilder: (context, index) {
                  final machineId = machines[index].id;
                  final data = machines[index].data() as Map<String, dynamic>;
                  final itemsCount = (data['items'] as List?)?.length ?? 0;

                  return Card(
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      title: Text(
                        machineId,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        '$itemsCount Item Checklist',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteMachine(machineId),
                      ),
                      onTap: () {
                        // Buka layar 2 buat ngedit item di dalemnya
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChecklistItemsManageScreen(
                              machineId: machineId,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddMachineDialog,
        backgroundColor: const Color(0xFF673AB7),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Tambah Mesin',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

// ============================================================================
// LAYAR 2: KELOLA ITEM DALAM MESIN (Mekar dari Layar 1)
// ============================================================================
class ChecklistItemsManageScreen extends StatefulWidget {
  final String machineId;
  const ChecklistItemsManageScreen({super.key, required this.machineId});

  @override
  State<ChecklistItemsManageScreen> createState() =>
      _ChecklistItemsManageScreenState();
}

class _ChecklistItemsManageScreenState
    extends State<ChecklistItemsManageScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Modal Tambah / Edit Item
  void _showItemModal(List<dynamic> currentItems, {int? editIndex}) {
    final itemController = TextEditingController(
      text: editIndex != null ? currentItems[editIndex]['item'] : '',
    );
    final standardController = TextEditingController(
      text: editIndex != null ? currentItems[editIndex]['standard'] : '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          editIndex == null ? 'Tambah Item' : 'Edit Item',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: itemController,
              decoration: const InputDecoration(
                labelText: 'Nama Item (Cth: MOTOR_Bearing)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: standardController,
              decoration: const InputDecoration(
                labelText: 'Standar (Cth: Tidak Kasar)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF673AB7),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (itemController.text.isEmpty ||
                  standardController.text.isEmpty)
                return;

              // Racik List baru
              List<dynamic> updatedItems = List.from(currentItems);
              Map<String, String> newItem = {
                'item': itemController.text.trim(),
                'standard': standardController.text.trim(),
              };

              if (editIndex == null) {
                updatedItems.add(newItem); // Tambah baru
              } else {
                updatedItems[editIndex] = newItem; // Timpa yang lama
              }

              // Update List ke Firebase
              await _db
                  .collection('checklist_templates')
                  .doc(widget.machineId)
                  .update({'items': updatedItems});
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  // Modal Hapus Item
  void _deleteItem(List<dynamic> currentItems, int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Item?'),
        content: Text('Yakin mau menghapus "${currentItems[index]['item']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              List<dynamic> updatedItems = List.from(currentItems);
              updatedItems.removeAt(index); // Hapus dari array

              await _db
                  .collection('checklist_templates')
                  .doc(widget.machineId)
                  .update({'items': updatedItems});
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Hapus'),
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
          'Items: ${widget.machineId}',
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF673AB7),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: StreamBuilder<DocumentSnapshot>(
            stream: _db
                .collection('checklist_templates')
                .doc(widget.machineId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFF673AB7)),
                );
              if (!snapshot.hasData || !snapshot.data!.exists)
                return const Center(child: Text('Data tidak ditemukan.'));

              final data = snapshot.data!.data() as Map<String, dynamic>;
              final items = data['items'] as List<dynamic>? ?? [];

              return Column(
                children: [
                  Expanded(
                    child: items.isEmpty
                        ? const Center(
                            child: Text('Belum ada item untuk mesin ini.'),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return Card(
                                elevation: 1,
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(
                                    item['item'] ?? '-',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Standar: ${item['standard'] ?? '-'}',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit,
                                          color: Colors.blue,
                                        ),
                                        onPressed: () => _showItemModal(
                                          items,
                                          editIndex: index,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () =>
                                            _deleteItem(items, index),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  // Tombol Tambah Item di bawah
                  Container(
                    padding: const EdgeInsets.all(16),
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _showItemModal(items),
                      icon: const Icon(Icons.add),
                      label: const Text(
                        'Tambah Item Baru',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF673AB7),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
