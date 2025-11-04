import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:hive/hive.dart';
import 'package:med_remind_app/models/drug_info_model.dart';
import 'package:med_remind_app/models/medicine_model.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';

class BackendService {
  final String _currencyApiKey = "5578d9f03ad0d590314db621";

  static final BackendService _instance = BackendService._internal();
  factory BackendService() => _instance;
  BackendService._internal();
  final _secureStorage = const FlutterSecureStorage();
  Future<Box> _openUserBox() async => await Hive.openBox('users');
  Future<Box> _openMedicineBox() async => await Hive.openBox('medicines');
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<bool> registerUser(String name, String username, String email,
      String password, String dob) async {
    final box = await _openUserBox();
    if (box.values.any((user) => user['email'] == email) ||
        box.values.any((user) => user['username'] == username)) {
      return false;
    }
    final hashedPassword = _hashPassword(password);
    await box.add({
      'name': name,
      'username': username,
      'email': email,
      'password': hashedPassword,
      'dob': dob,
      'photoPath': null,
      'nim': null,
      'hobby': null
    });
    return true;
  }

  Future<bool> loginUser(String email, String password) async {
    final box = await _openUserBox();
    final inputPasswordHash = _hashPassword(password);
    for (var key in box.keys) {
      final user = box.get(key);
      if (user['email'] == email && user['password'] == inputPasswordHash) {
        await _secureStorage.write(key: 'auth_token', value: key.toString());
        return true;
      }
    }
    return false;
  }

  Future<void> logoutUser() async =>
      await _secureStorage.delete(key: 'auth_token');
  Future<int?> _getCurrentUserId() async {
    final userIdStr = await _secureStorage.read(key: 'auth_token');
    return userIdStr != null ? int.parse(userIdStr) : null;
  }

  Future<Map<String, dynamic>?> getCurrentUserDetails() async {
    final box = await _openUserBox();
    final userId = await _getCurrentUserId();
    if (userId != null) {
      final userDetails = box.get(userId);
      if (userDetails != null) return Map<String, dynamic>.from(userDetails);
    }
    return null;
  }

  Future<void> updateUserProfile({
    required String name,
    required String nim,
    required String hobby,
    File? newPhoto,
  }) async {
    final box = await _openUserBox();
    final userId = await _getCurrentUserId();
    if (userId == null) return;

    final userDetails = box.get(userId) as Map?;
    if (userDetails == null) return;

    String? photoPath = userDetails['photoPath'];

    if (newPhoto != null) {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'profile_$userId.jpg';
      final savedImage = await newPhoto.copy('${appDir.path}/$fileName');
      photoPath = savedImage.path;
    }

    await box.put(userId, {
      ...userDetails,
      'name': name,
      'nim': nim,
      'hobby': hobby,
      'photoPath': photoPath,
    });
  }

  Future<void> addMedicine(Map<String, dynamic> medicineData) async {
    final box = await _openMedicineBox();
    final userId = await _getCurrentUserId();
    if (userId == null) return;
    medicineData['userId'] = userId;
    await box.add(medicineData);
  }

  Future<List<Map<String, dynamic>>> getMedicines() async {
    final box = await _openMedicineBox();
    final userId = await _getCurrentUserId();
    if (userId == null) return [];
    final List<Map<String, dynamic>> medicines = [];
    for (var key in box.keys) {
      final med = box.get(key);
      if (med['userId'] == userId) {
        medicines.add({
          'id': key,
          ...Map<String, dynamic>.from(med),
        });
      }
    }
    return medicines;
  }

  Future<void> deleteMedicine(int id) async =>
      await (await _openMedicineBox()).delete(id);
  Future<List<String>> searchDrugFromAPI(String query) async {
    if (query.length < 3) return [];
    final url = Uri.parse(
        'https://api.fda.gov/drug/label.json?search=openfda.brand_name:"$query*"&limit=5');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null) {
          final List results = data['results'];
          return results
              .map((e) => e['openfda']['brand_name'][0] as String)
              .toSet()
              .toList();
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>?> getCurrencyConversion(
      String baseCurrency) async {
    final url = Uri.parse(
        'https://v6.exchangerate-api.com/v6/$_currencyApiKey/latest/$baseCurrency');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['result'] == 'success') return data['conversion_rates'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> openMapsForPharmacies(double latitude, double longitude) async {
    final uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=apotek&ll=$latitude,$longitude');
    try {
      bool launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        launched = await launchUrl(uri);
      }
      return launched;
    } catch (e) {
      return false;
    }
  }

  Future<DrugInfo?> getDrugDetailsFromAPI(String drugName) async {
    final url = Uri.parse(
        'https://api.fda.gov/drug/label.json?search=(openfda.brand_name:"$drugName" OR openfda.generic_name:"$drugName")&limit=1');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          return DrugInfo.fromJson(data);
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<List<DrugInfo>> getDrugListDetailsFromAPI(
      List<String> drugNames) async {
    List<DrugInfo> drugInfoList = [];
    for (String name in drugNames) {
      final info = await getDrugDetailsFromAPI(name);
      if (info != null) {
        drugInfoList.add(info);
      }
    }
    return drugInfoList;
  }

  Future<void> insertMedicine(Medicine medicine) async {}
}
