import 'package:cloud_firestore/cloud_firestore.dart';

// ==========================================
// 1. MODEL USER & AKSES
// Berdasarkan logic role di Kotlin lu
// ==========================================
class UserModel {
  final String email;
  final String role;
  final Map<String, dynamic> accessRights;

  UserModel({
    required this.email,
    required this.role,
    required this.accessRights,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      email: json['email'] ?? '',
      role: json['role'] ?? 'user',
      accessRights: json['access_rights'] ?? {},
    );
  }

  // Helper untuk ngecek hak akses (Sama kayak logic di SubMenuActivity)
  bool hasAccess(String key) {
    if (role == 'admin') return true;
    return accessRights[key] == true;
  }
}

// ==========================================
// 2. MODEL SPAREPART
// ==========================================
class Sparepart {
  String id;
  String name;
  int quantity;
  String? location;

  Sparepart({
    required this.id,
    required this.name,
    this.quantity = 0,
    this.location,
  });

  factory Sparepart.fromJson(Map<String, dynamic> json, String docId) {
    return Sparepart(
      id: docId,
      name: json['name'] ?? '',
      quantity: json['quantity']?.toInt() ?? 0,
      location: json['location'],
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'quantity': quantity, 'location': location};
  }
}

// ==========================================
// 3. MODEL TOOLKEEPER
// ==========================================
class Tool {
  String id;
  String name;
  String status;
  String? currentBorrower;
  String? currentHolderId;
  String? lastBorrower;
  bool isBorrowed;
  String? location;
  DateTime? borrowTimestamp;

  Tool({
    required this.id,
    required this.name,
    this.status = "TERSEDIA",
    this.currentBorrower,
    this.currentHolderId,
    this.lastBorrower,
    this.isBorrowed = false,
    this.location,
    this.borrowTimestamp,
  });

  factory Tool.fromJson(Map<String, dynamic> json, String docId) {
    return Tool(
      id: docId,
      name: json['name'] ?? '',
      status: json['status'] ?? 'TERSEDIA',
      // MAPPING AMAN: Ambil dari currentHolderName di database lu
      currentBorrower: json['currentHolderName'],
      currentHolderId: json['currentHolderId'],
      lastBorrower: json['lastBorrower'],
      isBorrowed: json['isBorrowed'] ?? false,
      location: json['location'],
      borrowTimestamp: (json['borrowTimestamp'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'status': status,
      // MAPPING AMAN: Tulis balik ke currentHolderName
      'currentHolderName': currentBorrower,
      'currentHolderId': currentHolderId,
      'lastBorrower': lastBorrower,
      'isBorrowed': isBorrowed,
      'location': location,
      'borrowTimestamp': borrowTimestamp != null
          ? Timestamp.fromDate(borrowTimestamp!)
          : FieldValue.serverTimestamp(),
    };
  }
}

// ==========================================
// 4. MODEL HAULING TRIP (TRUK)
// ==========================================
class HaulingTrip {
  String id;
  String? unitId;
  String? driverName;
  String? haulerCompany;
  double netWeightWashingPlant;
  double netWeightPort;
  String? status;
  bool isCostAnomaly;
  bool isShrinkageAnomaly;
  bool isDurationAnomaly;
  DateTime? timeDepartWashingPlant;
  DateTime? timeArrivePort;

  HaulingTrip({
    required this.id,
    this.unitId,
    this.driverName,
    this.haulerCompany,
    this.netWeightWashingPlant = 0.0,
    this.netWeightPort = 0.0,
    this.status,
    this.isCostAnomaly = false,
    this.isShrinkageAnomaly = false,
    this.isDurationAnomaly = false,
    this.timeDepartWashingPlant,
    this.timeArrivePort,
  });

  factory HaulingTrip.fromJson(Map<String, dynamic> json, String docId) {
    return HaulingTrip(
      id: docId,
      unitId: json['unitId'],
      driverName: json['driverName'],
      haulerCompany: json['haulerCompany'],
      netWeightWashingPlant: (json['netWeightWashingPlant'] ?? 0).toDouble(),
      netWeightPort: (json['netWeightPort'] ?? 0).toDouble(),
      status: json['status'],
      isCostAnomaly: json['isCostAnomaly'] ?? false,
      isShrinkageAnomaly: json['isShrinkageAnomaly'] ?? false,
      isDurationAnomaly: json['isDurationAnomaly'] ?? false,
      timeDepartWashingPlant: (json['timeDepartWashingPlant'] as Timestamp?)
          ?.toDate(),
      timeArrivePort: (json['timeArrivePort'] as Timestamp?)?.toDate(),
    );
  }
}
