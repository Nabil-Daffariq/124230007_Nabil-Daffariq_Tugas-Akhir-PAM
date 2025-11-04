import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:med_remind_app/models/drug_info_model.dart';
import 'package:med_remind_app/services/app_state_service.dart';
import 'package:med_remind_app/services/backend_service.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';
import 'package:geocoding/geocoding.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final BackendService _backendService = BackendService();
  final AppStateService _appStateService = AppStateService();
  final TextEditingController _searchController = TextEditingController();
  Future<List<DrugInfo>>? _drugInfoFuture;
  List<DrugInfo> _allDrugs = [];
  List<DrugInfo> _filteredDrugs = [];
  String _userName = '';
  String _currentLocation = 'Memuat lokasi...';

  final Map<String, String> _timezones = {
    'Asia/Jakarta': 'WIB',
    'Asia/Makassar': 'WITA',
    'Asia/Jayapura': 'WIT',
    'Europe/London': 'London'
  };
  final List<String> _commonDrugs = [
    'Paracetamol',
    'Ibuprofen',
    'Amoxicillin',
    'Loratadine',
    'Omeprazole',
    'Simvastatin',
    'Metformin',
    'Amlodipine',
    'Cetirizine',
    'Pseudoephedrine',
    'Ranitidine',
    'Diphenhydramine',
    'Gabapentin',
    'Aspirin',
    'Ciprofloxacin',
    'Atorvastatin',
    'Lisinopril',
    'Azithromycin',
    'Albuterol',
    'Sertraline',
    'Naproxen',
    'Dextromethorphan',
    'Guaifenesin',
    'Loperamide',
    'Furosemide',
    'Metoprolol',
    'Prednisone',
    'Levothyroxine',
    'Clopidgrel',
    'Tamsulosin'
  ];
  final Map<String, String> _infoSectionTitles = {
    'purpose': 'Kegunaan Umum',
    'indications_and_usage': 'Indikasi & Penggunaan'
  };
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadDrugInfo();
    _getCurrentLocation();
    _searchController.addListener(_filterDrugList);
    _searchController.addListener(() => setState(() {}));
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (mounted) setState(() => _currentLocation = 'Izin lokasi ditolak');
        return;
      }
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium);
      List<Placemark> placemarks =
          await placemarkFromCoordinates(position.latitude, position.longitude);

      if (placemarks.isNotEmpty && mounted) {
        Placemark place = placemarks[0];

        final addressParts = <String>[];
        if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          addressParts.add(place.subLocality!);
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          addressParts.add(place.locality!);
        }
        if (place.subAdministrativeArea != null &&
            place.subAdministrativeArea!.isNotEmpty) {
          if (!addressParts.contains(place.subAdministrativeArea!)) {
            addressParts.add(place.subAdministrativeArea!);
          }
        }
        String detailedLocation = addressParts.join(', ');

        setState(() {
          _currentLocation = detailedLocation.isNotEmpty
              ? detailedLocation
              : 'Lokasi tidak terdeteksi';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _currentLocation = 'Gagal memuat lokasi');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final userDetails = await _backendService.getCurrentUserDetails();
    if (userDetails != null && mounted) {
      setState(() {
        _userName = userDetails['username'] ?? 'Pengguna';
      });
    }
  }

  void _loadDrugInfo() {
    setState(() {
      _drugInfoFuture = _backendService.getDrugListDetailsFromAPI(_commonDrugs)
        ..then((drugList) {
          if (mounted) {
            setState(() {
              _allDrugs = drugList;
              _filteredDrugs = drugList;
            });
          }
        });
    });
  }

  void _filterDrugList() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredDrugs = _allDrugs
          .where((drug) =>
              drug.brandName.toLowerCase().contains(query) ||
              drug.genericName.toLowerCase().contains(query))
          .toList();
    });
  }

  Future<void> _findPharmacies() async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(child: CircularProgressIndicator()));
    try {
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      final uri = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=apotek&ll=${position.latitude},${position.longitude}');
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Tidak bisa membuka Google Maps.');
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _loadDrugInfo();
            _getCurrentLocation();
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 20),
            children: [
              _buildHeaderSection(),
              _buildLocationSection(),
              _buildDrugInfoSection(),
              _buildLbsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: ValueListenableBuilder<String>(
        valueListenable: _appStateService.selectedTimezone,
        builder: (context, selectedTimezone, child) {
          final location = tz.getLocation(selectedTimezone);
          final now = tz.TZDateTime.now(location);
          final formattedTime = DateFormat('HH:mm:ss').format(now);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _userName.isNotEmpty ? 'Halo, $_userName' : 'Jelajahi',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    formattedTime,
                    style: GoogleFonts.robotoMono(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      // --- WARNA JAM KEMBALI KE BIRU ---
                      color: Theme.of(context).colorScheme.primary,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20)),
                    child: DropdownButton<String>(
                      dropdownColor: Colors.white,
                      value: selectedTimezone,
                      isDense: true,
                      underline: const SizedBox(),
                      icon: Icon(Icons.public,
                          color: Theme.of(context).colorScheme.primary,
                          size: 20),
                      items: _timezones.entries
                          .map((entry) => DropdownMenuItem<String>(
                              value: entry.key,
                              child: Text(_timezones[entry.key]!,
                                  style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.w500))))
                          .toList(),
                      onChanged: (newValue) {
                        if (newValue != null) {
                          _appStateService.selectedTimezone.value = newValue;
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLocationSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 8.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: Colors.blue[50],
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Row(
          children: [
            Icon(Icons.location_on,
                color: Theme.of(context).colorScheme.primary, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _currentLocation,
                style: GoogleFonts.poppins(
                    color: Colors.grey[700],
                    fontSize: 13,
                    fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrugInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: TextFormField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari info obat...',
                prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: Colors.grey[400]),
                        onPressed: () => _searchController.clear())
                    : null,
              ),
            )),
        FutureBuilder<List<DrugInfo>>(
          future: _drugInfoFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                _allDrugs.isEmpty) {
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator()));
            }
            if (snapshot.hasError ||
                (_allDrugs.isEmpty &&
                    snapshot.connectionState != ConnectionState.waiting)) {
              return const Center(
                  child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('Gagal memuat info obat.')));
            }
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.9),
              itemCount: _filteredDrugs.length,
              itemBuilder: (context, index) {
                final drug = _filteredDrugs[index];
                return GestureDetector(
                  onTap: () => _showFullDrugInfoDialog(drug),
                  child: Container(
                      padding: const EdgeInsets.all(8.0),
                      decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Colors.grey[200]!)),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.medical_services_outlined,
                                size: 40,
                                color: Theme.of(context).colorScheme.primary),
                            const SizedBox(height: 8),
                            Text(drug.brandName,
                                style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis)
                          ])),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildLbsSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
      child: Column(
        children: [
          const Icon(Icons.map_outlined, size: 40, color: Colors.grey),
          const SizedBox(height: 8),
          const Text("Butuh obat segera?",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text("Temukan apotek terdekat di sekitar lokasi Anda.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[600])),
          const SizedBox(height: 16),
          ElevatedButton.icon(
              onPressed: _findPharmacies,
              icon: const Icon(Icons.location_on_outlined, size: 20),
              label: const Text('Tampilkan Peta Apotek'))
        ],
      ),
    );
  }

  void _showFullDrugInfoDialog(DrugInfo drug) {
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              title: Text(drug.brandName,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                    Text("Nama Generik: ${drug.genericName}",
                        style: TextStyle(
                            color: Colors.grey[700],
                            fontStyle: FontStyle.italic)),
                    const Divider(height: 20),
                    _buildInfoSectionDialog('purpose', drug.purpose),
                    _buildInfoSectionDialog(
                        'indications_and_usage', drug.indicationsAndUsage)
                  ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text("Tutup"))
              ],
            ));
  }

  Widget _buildInfoSectionDialog(String key, String content) {
    if (content.isEmpty || content == 'Informasi tidak tersedia') {
      return const SizedBox.shrink();
    }
    final String title = _infoSectionTitles[key] ?? key;
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Theme.of(context).colorScheme.primary)),
          const SizedBox(height: 4),
          Text(content, style: const TextStyle(fontSize: 14))
        ]));
  }
}
