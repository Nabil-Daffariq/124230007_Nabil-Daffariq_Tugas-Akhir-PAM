import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:med_remind_app/services/backend_service.dart';
import 'package:flutter_alarm_clock/flutter_alarm_clock.dart';

class AddMedicineScreen extends StatefulWidget {
  final String selectedTimezone;
  const AddMedicineScreen({super.key, required this.selectedTimezone});
  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  final _formKey = GlobalKey<FormState>();
  final _backendService = BackendService();
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _priceController = TextEditingController();
  final List<TimeOfDay?> _selectedTimes = [];
  final List<TextEditingController> _timeControllers = [];
  String? _selectedType;
  int? _selectedFrequency;
  List<String> _apiSuggestions = [];
  Timer? _suggestionDebounce;
  bool _isApiLoading = false;
  bool _isSaving = false;
  final List<String> _medicineTypes = [
    'Tablet',
    'Kapsul',
    'Sirup',
    'Oles',
    'Lainnya'
  ];
  final List<int> _frequencies = [1, 2, 3, 4];

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _nameController.removeListener(_onSearchChanged);
    _nameController.dispose();
    _dosageController.dispose();
    _priceController.dispose();
    for (var controller in _timeControllers) {
      controller.dispose();
    }
    _suggestionDebounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_suggestionDebounce?.isActive ?? false) _suggestionDebounce!.cancel();
    setState(() => _isApiLoading = true);
    _suggestionDebounce = Timer(const Duration(milliseconds: 500), () async {
      if (_nameController.text.length > 2) {
        final suggestions =
            await _backendService.searchDrugFromAPI(_nameController.text);
        if (mounted) setState(() => _apiSuggestions = suggestions);
      } else {
        if (mounted) setState(() => _apiSuggestions = []);
      }
      if (mounted) setState(() => _isApiLoading = false);
    });
  }

  void _onFrequencyChanged(int? newFrequency) {
    setState(() {
      _selectedFrequency = newFrequency;
      _selectedTimes.clear();
      for (var controller in _timeControllers) {
        controller.dispose();
      }
      _timeControllers.clear();
      if (newFrequency != null) {
        for (int i = 0; i < newFrequency; i++) {
          _selectedTimes.add(null);
          _timeControllers.add(TextEditingController());
        }
      }
    });
  }

  Future<void> _selectTime(int index) async {
    final TimeOfDay? picked = await showTimePicker(
        context: context,
        initialTime: _selectedTimes[index] ?? TimeOfDay.now());
    if (picked != null) {
      setState(() {
        _selectedTimes[index] = picked;
        final now = DateTime.now();
        final dt =
            DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
        _timeControllers[index].text = DateFormat('h:mm a', 'en_US').format(dt);
      });
    }
  }

  Future<void> _saveMedicine() async {
    if (!_formKey.currentState!.validate() ||
        _selectedTimes.any((t) => t == null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Harap isi semua field yang wajib.'),
          backgroundColor: Colors.orange));
      return;
    }
    setState(() => _isSaving = true);

    try {
      final List<String> timeStrings =
          _timeControllers.map((c) => c.text).toList();
      for (int i = 0; i < _selectedTimes.length; i++) {
        final time = _selectedTimes[i]!;
        FlutterAlarmClock.createAlarm(
            hour: time.hour,
            minutes: time.minute,
            title: 'Waktunya minum ${_nameController.text}');
      }

      final medicineData = {
        'name': _nameController.text,
        'dosage': _dosageController.text,
        'type': _selectedType!,
        'frequency': _selectedFrequency!,
        'times': timeStrings,
        'notificationIds': [],
        'timezone': widget.selectedTimezone,
        'price': _priceController.text.isNotEmpty
            ? double.tryParse(_priceController.text)
            : null,
        'currency': 'IDR',
      };
      await _backendService.addMedicine(medicineData);

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Obat Baru')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                      labelText: 'Nama Obat',
                      hintText: 'cth: Paracetamol',
                      border: const OutlineInputBorder(),
                      suffixIcon: _isApiLoading
                          ? const Padding(
                              padding: EdgeInsets.all(10.0),
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : null),
                  validator: (v) => v!.isEmpty ? 'Wajib diisi' : null),
              if (_apiSuggestions.isNotEmpty)
                Container(
                  height: 150,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.grey.withOpacity(0.2),
                            spreadRadius: 1,
                            blurRadius: 5)
                      ]),
                  child: ListView.builder(
                    itemCount: _apiSuggestions.length,
                    itemBuilder: (context, index) {
                      final suggestion = _apiSuggestions[index];
                      return ListTile(
                          title: Text(suggestion),
                          onTap: () {
                            setState(() {
                              _nameController.text = suggestion;
                              _isApiLoading = false;
                              _apiSuggestions = [];
                              _suggestionDebounce?.cancel();
                            });
                          });
                    },
                  ),
                ),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _dosageController,
                  decoration: const InputDecoration(
                      labelText: 'Dosis',
                      hintText: 'cth: 1 tablet',
                      border: OutlineInputBorder()),
                  validator: (v) => v!.isEmpty ? 'Wajib diisi' : null),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                    child: DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                            labelText: 'Tipe', border: OutlineInputBorder()),
                        initialValue: _selectedType,
                        items: _medicineTypes
                            .map((t) =>
                                DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedType = v),
                        validator: (v) => v == null ? 'Wajib' : null)),
                const SizedBox(width: 16),
                Expanded(
                    child: DropdownButtonFormField<int>(
                        decoration: const InputDecoration(
                            labelText: 'Frekuensi',
                            border: OutlineInputBorder()),
                        hint: const Text('...x sehari'),
                        initialValue: _selectedFrequency,
                        items: _frequencies
                            .map((f) => DropdownMenuItem(
                                value: f, child: Text('$f x sehari')))
                            .toList(),
                        onChanged: _onFrequencyChanged,
                        validator: (v) => v == null ? 'Wajib' : null)),
              ]),
              const SizedBox(height: 16),
              const Divider(),
              if (_selectedFrequency != null)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text('Waktu Konsumsi',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16))),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _timeControllers.length,
                itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: TextFormField(
                        controller: _timeControllers[index],
                        readOnly: true,
                        decoration: InputDecoration(
                            labelText: 'Waktu ke-${index + 1}',
                            border: const OutlineInputBorder(),
                            suffixIcon: const Icon(Icons.access_time)),
                        onTap: () => _selectTime(index),
                        validator: (v) => v!.isEmpty ? 'Wajib diisi' : null)),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Text('Informasi Tambahan (Opsional)',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16))),
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'Harga (Rp)',
                  border: OutlineInputBorder(),
                  prefixText: 'Rp ',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                  onPressed: _isSaving ? null : _saveMedicine,
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: _isSaving
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 3))
                      : const Text('Simpan Pengingat')),
            ],
          ),
        ),
      ),
    );
  }
}
