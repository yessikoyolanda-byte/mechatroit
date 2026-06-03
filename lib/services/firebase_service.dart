import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/data_models.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ==========================================
  // 1. FUNGSI USER & AUTH
  // ==========================================
  Future<UserModel?> getUserData(String email) async {
    try {
      DocumentSnapshot doc = await _db
          .collection('user_roles')
          .doc(email)
          .get();
      if (doc.exists)
        return UserModel.fromJson(doc.data() as Map<String, dynamic>);
      return null;
    } catch (e) {
      return null;
    }
  }

  // ==========================================
  // 2. FUNGSI GUDANG (SPAREPART & TRANSAKSI)
  // ==========================================
  Stream<List<Sparepart>> getSparepartsStream() {
    return _db.collection('spareparts').orderBy('name').snapshots().map((
      snapshot,
    ) {
      return snapshot.docs
          .map((doc) => Sparepart.fromJson(doc.data(), doc.id))
          .toList();
    });
  }

  Future<void> _logTransaction(
    String sparepartId,
    String sparepartName,
    int quantity,
    String type,
    String notes,
  ) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final username =
        prefs.getString('logged_in_user_name') ??
        user.displayName ??
        'Unknown User';

    await _db.collection('sparepart_transactions').add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'sparepartId': sparepartId,
      'sparepartName': sparepartName,
      'quantity': quantity,
      'type': type,
      'notes': notes,
      'userId': user.uid,
      'username': username,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addIncomingSparepart(
    String name,
    int quantity,
    String notes,
  ) async {
    var query = await _db
        .collection('spareparts')
        .where('name', isEqualTo: name)
        .get();
    String docId = '';
    if (query.docs.isNotEmpty) {
      docId = query.docs.first.id;
      var currentQty = (query.docs.first.data()['quantity'] ?? 0).toInt();
      await _db.collection('spareparts').doc(docId).update({
        'quantity': currentQty + quantity,
      });
    } else {
      var newDoc = await _db.collection('spareparts').add({
        'name': name,
        'quantity': quantity,
        'location': '-',
      });
      docId = newDoc.id;
    }
    await _logTransaction(docId, name, quantity, 'IN', notes);
  }

  Future<void> addOutgoingSparepart(
    String name,
    int quantity,
    String notes,
  ) async {
    var query = await _db
        .collection('spareparts')
        .where('name', isEqualTo: name)
        .get();
    if (query.docs.isEmpty) throw Exception("Barang tidak ditemukan!");
    var doc = query.docs.first;
    var currentQty = (doc.data()['quantity'] ?? 0).toInt();
    if (currentQty < quantity)
      throw Exception("Stok tidak mencukupi! Sisa stok: $currentQty");

    await _db.collection('spareparts').doc(doc.id).update({
      'quantity': currentQty - quantity,
    });
    await _logTransaction(doc.id, name, quantity, 'OUT', notes);
  }

  Future<void> performStockOpname(
    String name,
    int actualQty,
    String notes,
  ) async {
    var query = await _db
        .collection('spareparts')
        .where('name', isEqualTo: name)
        .get();
    if (query.docs.isEmpty)
      throw Exception("Barang tidak ditemukan di sistem!");

    var doc = query.docs.first;
    int systemQty = (doc.data()['quantity'] ?? 0).toInt();
    if (systemQty == actualQty) throw Exception("Stok sistem dan fisik sama.");

    int difference = actualQty - systemQty;
    String opnameType = difference > 0 ? 'OPNAME_IN' : 'OPNAME_OUT';

    await _db.collection('spareparts').doc(doc.id).update({
      'quantity': actualQty,
    });
    await _logTransaction(
      doc.id,
      name,
      difference.abs(),
      opnameType,
      'Sistem: $systemQty, Aktual: $actualQty. $notes',
    );
  }

  // ==========================================
  // 3. FUNGSI TOOLKEEPER
  // ==========================================
  Future<List<String>> getMechanics() async {
    try {
      var snapshot = await _db.collection('mechanics').get();
      if (snapshot.docs.isNotEmpty)
        return snapshot.docs
            .map((doc) => doc.data()['name'].toString())
            .toList();
    } catch (e) {
      print("Error: $e");
    }
    return ["Mekanik A", "Mekanik B", "Mekanik C"];
  }

  Future<void> addTool(String toolId, String name, String location) async {
    var doc = await _db.collection('tools').doc(toolId).get();
    if (doc.exists) throw Exception("ID Tool sudah terdaftar!");
    await _db.collection('tools').doc(toolId).set({
      'toolId': toolId,
      'name': name,
      'location': location,
      'status': 'TERSEDIA',
      'borrowed': false,
      'currentHolderName': null,
    });
  }

  Future<void> addToolReport(String toolName, String description) async {
    await _db.collection('tool_reports').add({
      'toolName': toolName,
      'description': description,
      'status': 'OPEN',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // 4. FUNGSI HAULING
  // ==========================================
  Stream<List<HaulingTrip>> getLiveHaulingTrips() {
    return _db
        .collection('hauling_trips')
        .where('status', isEqualTo: 'ON_TRIP_TO_PORT')
        .orderBy('timeDepartWashingPlant', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => HaulingTrip.fromJson(doc.data(), doc.id))
              .toList();
        });
  }

  // ==========================================
  // 5. FUNGSI MAINTENANCE (BARU)
  // ==========================================

  // Mengambil daftar temuan rusak (status OPEN)
  Stream<QuerySnapshot> getOpenFindings() {
    return _db
        .collection('checklist_results')
        .where('status', isEqualTo: 'OPEN')
        .snapshots();
  }

  // Menyelesaikan / Memperbaiki temuan
  Future<void> resolveFinding(String docId) async {
    await _db.collection('checklist_results').doc(docId).update({
      'status':
          'CLOSED', // Sesuai dengan screenshot database lu yg statusnya CLOSED
    });
  }

  // Mengirim daftar order sparepart
  Future<void> submitPartOrders(List<Map<String, dynamic>> orderList) async {
    final user = _auth.currentUser;
    final prefs = await SharedPreferences.getInstance();
    final username =
        prefs.getString('logged_in_user_name') ??
        user?.displayName ??
        'Unknown';

    var batch = _db.batch();
    for (var order in orderList) {
      var docRef = _db
          .collection('part_orders')
          .doc(); // Bikin ID dokumen baru otomatis
      batch.set(docRef, {
        'machineId': order['machineId'],
        'partId': order['partId'],
        'partName': order['partName'],
        'quantityRequested': order['qty'],
        'requestDate': FieldValue.serverTimestamp(),
        'requestedBy': username,
        'status': 'PURCHASE_REQUEST', // Sesuai SS database lu
      });
    }
    await batch.commit(); // Eksekusi semua secara bersamaan
  }
}
