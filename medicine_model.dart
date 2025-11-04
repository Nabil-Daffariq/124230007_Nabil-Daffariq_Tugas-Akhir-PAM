import 'package:hive/hive.dart';
part 'medicine_model.g.dart';

@HiveType(typeId: 1)
class Medicine extends HiveObject {
  @HiveField(0)
  int? id;
  @HiveField(1)
  final String name;
  @HiveField(2)
  final String dosage;
  @HiveField(3)
  final String type;
  @HiveField(4)
  final int frequency;
  @HiveField(5)
  final List<String> times;
  @HiveField(6)
  final double? price;
  @HiveField(7)
  final String? currency;
  @HiveField(8)
  final List<int>? notificationIds;
  @HiveField(9)
  final String timezone;

  Medicine({
    this.id,
    required this.name,
    required this.dosage,
    required this.type,
    required this.frequency,
    required this.times,
    this.price,
    this.currency,
    this.notificationIds,
    required this.timezone,
  });

  factory Medicine.fromMap(Map<String, dynamic> map) {
    List<String> timesFromMap = [];
    if (map['times'] is List) {
      timesFromMap = List<String>.from(map['times']);
    } else if (map['time'] is String) {
      timesFromMap.add(map['time']);
    }

    List<int>? idsFromMap = [];
    if (map['notificationIds'] is List) {
      idsFromMap = List<int>.from(map['notificationIds']);
    } else if (map['notificationId'] is int) {
      idsFromMap.add(map['notificationId']);
    }

    return Medicine(
      id: map['id'],
      name: map['name'],
      dosage: map['dosage'],
      type: map['type'],
      frequency: map['frequency'],
      times: timesFromMap,
      price: map['price'],
      currency: map['currency'],
      notificationIds: idsFromMap,
      timezone: map['timezone'] ?? 'Asia/Jakarta',
    );
  }
}
