import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class LbsTestScreen extends StatelessWidget {
  const LbsTestScreen({super.key});

  Future<void> _launchMaps(BuildContext context) async {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(child: CircularProgressIndicator()));

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
            'Izin lokasi ditolak. Buka pengaturan aplikasi untuk mengizinkan.');
      }

      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      final uri = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=apotek&ll=${position.latitude},${position.longitude}');

      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();

      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Tidak bisa membuka aplikasi peta.');
      }
    } catch (e) {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tes LBS Murni')),
      body: Center(
        child: ElevatedButton.icon(
          icon: const Icon(Icons.map),
          label: const Text('Jalankan Tes Buka Peta'),
          onPressed: () => _launchMaps(context),
        ),
      ),
    );
  }
}
