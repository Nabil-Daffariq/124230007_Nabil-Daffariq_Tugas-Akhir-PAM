import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:med_remind_app/models/medicine_model.dart';
import 'package:med_remind_app/screens/add_medicine_screen.dart';
import 'package:med_remind_app/services/app_state_service.dart';
import 'package:med_remind_app/services/backend_service.dart';
import 'package:med_remind_app/services/notification_service.dart';
import 'package:timezone/timezone.dart' as tz;

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});
  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  final BackendService _backendService = BackendService();
  final AppStateService _appStateService = AppStateService();
  Timer? _timer;
  bool _isLoading = true;
  List<Medicine> _cachedReminders = [];
  final Map<String, String> _timezones = {
    'Asia/Jakarta': 'WIB',
    'Asia/Makassar': 'WITA',
    'Asia/Jayapura': 'WIT',
    'Europe/London': 'London'
  };

  @override
  void initState() {
    super.initState();
    _loadReminders();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadReminders() async {
    if (_cachedReminders.isEmpty) setState(() => _isLoading = true);
    final newReminderMaps = await _backendService.getMedicines();
    if (mounted) {
      setState(() {
        _cachedReminders =
            newReminderMaps.map((map) => Medicine.fromMap(map)).toList();
        _isLoading = false;
      });
    }
  }

  void _navigateAndRefresh() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => AddMedicineScreen(
              selectedTimezone: _appStateService.selectedTimezone.value)),
    );
    if (result == true && mounted) _loadReminders();
  }

  void _showDetailsDialog(Medicine medicine) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text(medicine.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${medicine.dosage} - ${medicine.type}'),
              const Divider(height: 24),
              const Text('Jadwal Konsumsi:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              ...medicine.times
                  .map((time) =>
                      Text('- $time ${_timezones[medicine.timezone] ?? ''}'))
                  .toList(),
              const Divider(height: 24),
              if (medicine.price != null && medicine.currency != null)
                _CurrencyConverterWidget(
                  price: medicine.price!,
                  currency: medicine.currency!,
                  backendService: _backendService,
                )
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Tutup'))
        ],
      ),
    );
  }

  TimeOfDay? _parseTimeStringManual(String timeString) {
    try {
      final parts = timeString.split(' ');
      final timeParts = parts[0].split(':');
      final ampm = parts[1].toUpperCase();
      int hour = int.parse(timeParts[0]);
      final int minute = int.parse(timeParts[1]);
      if (ampm == 'PM' && hour < 12) hour += 12;
      if (ampm == 'AM' && hour == 12) hour = 0;
      return TimeOfDay(hour: hour, minute: minute);
    } catch (e) {
      try {
        final timeParts = timeString.split(':');
        final int hour = int.parse(timeParts[0]);
        final int minute = int.parse(timeParts[1]);
        return TimeOfDay(hour: hour, minute: minute);
      } catch (e2) {
        return null;
      }
    }
  }

  String _calculateNextCountdown(List<String> times, String timezone) {
    if (times.isEmpty) return 'Tidak ada jadwal';
    tz.TZDateTime? nextSchedule;
    final location = tz.getLocation(timezone);
    final now = tz.TZDateTime.now(location);
    for (var timeString in times) {
      final time = _parseTimeStringManual(timeString);
      if (time == null) continue;
      tz.TZDateTime currentSchedule = tz.TZDateTime(
          location, now.year, now.month, now.day, time.hour, time.minute);
      if (currentSchedule.isBefore(now)) {
        currentSchedule = currentSchedule.add(const Duration(days: 1));
      }
      if (nextSchedule == null || currentSchedule.isBefore(nextSchedule)) {
        nextSchedule = currentSchedule;
      }
    }
    if (nextSchedule == null) return "Jadwal tidak valid";
    final difference = nextSchedule.difference(now);
    if (difference.isNegative || difference.inSeconds <= 5) {
      return "waktunya minum obat anda!";
    }
    if (difference.inMinutes < 1) return "dalam ${difference.inSeconds} detik";
    if (difference.inHours < 1) return "dalam ${difference.inMinutes} menit";
    final hours = difference.inHours;
    final minutes = difference.inMinutes % 60;
    if (minutes == 0) return "dalam $hours jam";
    return "dalam $hours jam $minutes menit";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Pengingat Saya")),
      body: RefreshIndicator(
        onRefresh: _loadReminders,
        child: _buildBody(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateAndRefresh,
        tooltip: 'Tambah Pengingat',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_cachedReminders.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.notifications_active_outlined,
                size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text('Belum Ada Pengingat',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Poppins')),
            SizedBox(height: 8),
            Text('Tekan tombol + untuk menambahkan pengingat.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey)),
          ]),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: _cachedReminders.length,
      itemBuilder: (context, index) {
        final medicine = _cachedReminders[index];
        final countdownText =
            _calculateNextCountdown(medicine.times, medicine.timezone);
        return Dismissible(
          key: ValueKey(medicine.id),
          direction: DismissDirection.endToStart,
          onDismissed: (direction) async {
            if (medicine.notificationIds != null) {
              for (var id in medicine.notificationIds!) {
                await NotificationService().cancelNotification(id);
              }
            }
            await _backendService.deleteMedicine(medicine.id!);
            _loadReminders();
          },
          background: Container(
              color: Colors.redAccent,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: const Icon(Icons.delete, color: Colors.white)),
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: InkWell(
              onTap: () => _showDetailsDialog(medicine),
              borderRadius: BorderRadius.circular(15),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    CircleAvatar(
                        backgroundColor:
                            Theme.of(context).colorScheme.primary.withAlpha(25),
                        radius: 24,
                        child: Icon(Icons.medication_liquid_outlined,
                            color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(medicine.name,
                            style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                        Text('${medicine.dosage} - ${medicine.type}',
                            style: TextStyle(color: Colors.grey[600])),
                        const SizedBox(height: 4),
                        Text(countdownText,
                            style: TextStyle(
                                color:
                                    countdownText == "waktunya minum obat anda!"
                                        ? Colors.deepOrangeAccent
                                        : Theme.of(context).colorScheme.primary,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.bold)),
                      ],
                    )),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var time in medicine.times)
                            Text(time,
                                style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.w500,
                                    fontSize: 16)),
                          const SizedBox(height: 4),
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(4)),
                              child: Text(_timezones[medicine.timezone] ?? '',
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[700],
                                      fontWeight: FontWeight.w500)))
                        ])
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CurrencyConverterWidget extends StatefulWidget {
  final double price;
  final String currency;
  final BackendService backendService;
  const _CurrencyConverterWidget(
      {required this.price,
      required this.currency,
      required this.backendService});
  @override
  State<_CurrencyConverterWidget> createState() =>
      _CurrencyConverterWidgetState();
}

class _CurrencyConverterWidgetState extends State<_CurrencyConverterWidget> {
  final Map<String, String> _currenciesToConvert = {
    'USD': 'Dolar AS',
    'EUR': 'Euro',
    'JPY': 'Yen Jepang',
    'SGD': 'Dolar Singapura',
    'MYR': 'Ringgit Malaysia',
    'GBP': 'Pound Sterling (UK)',
    'AUD': 'Dolar Australia',
    'CAD': 'Dolar Kanada',
    'CHF': 'Franc Swiss',
    'CNY': 'Yuan Tiongkok',
    'KRW': 'Won Korea Selatan',
    'SAR': 'Riyal Arab Saudi',
    'THB': 'Baht Thailand',
    'HKD': 'Dolar Hong Kong',
  };

  String? _selectedTargetCurrency;
  String _conversionResult = '';
  bool _isLoading = false;

  Future<void> _convertCurrency() async {
    if (_selectedTargetCurrency == null) return;
    setState(() {
      _isLoading = true;
      _conversionResult = '';
    });
    final rates =
        await widget.backendService.getCurrencyConversion(widget.currency);
    if (rates != null && mounted) {
      final baseRate = rates[widget.currency]?.toDouble() ?? 1.0;
      final targetRate = rates[_selectedTargetCurrency]?.toDouble() ?? 0.0;
      final convertedValue = (widget.price / baseRate) * targetRate;
      String symbol = '$_selectedTargetCurrency ';
      int decimalDigits = 2;
      if (_selectedTargetCurrency == 'JPY' ||
          _selectedTargetCurrency == 'KRW') {
        decimalDigits = 0;
      }
      final format = NumberFormat.currency(
        locale: 'en_US',
        symbol: symbol,
        decimalDigits: decimalDigits,
      );

      setState(() => _conversionResult = format.format(convertedValue));
    } else {
      setState(() => _conversionResult = 'Gagal mengambil data');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Harga Tercatat:',
            style: TextStyle(fontWeight: FontWeight.bold)),
        Text(
            '${NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ').format(widget.price)} ${widget.currency}',
            style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          hint: const Text('Konversi ke...'),
          initialValue: _selectedTargetCurrency,
          items: _currenciesToConvert.entries
              .where((entry) => entry.key != widget.currency)
              .map((entry) {
            return DropdownMenuItem<String>(
              value: entry.key,
              child: Text(entry.value),
            );
          }).toList(),
          onChanged: (newValue) {
            setState(() => _selectedTargetCurrency = newValue);
            _convertCurrency();
          },
          decoration: InputDecoration(
              isDense: true,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
        ),
        const SizedBox(height: 8),
        if (_isLoading)
          const Center(
              child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator())),
        if (_conversionResult.isNotEmpty)
          Text(
            _conversionResult,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Theme.of(context).colorScheme.primary),
          ),
      ],
    );
  }
}
