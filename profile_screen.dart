import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:med_remind_app/services/backend_service.dart';
import 'package:med_remind_app/screens/login_screen.dart';
import 'package:med_remind_app/screens/edit_profile_screen.dart';
import 'package:med_remind_app/services/notification_service.dart';
import 'package:permission_handler/permission_handler.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final BackendService _backendService = BackendService();
  final NotificationService _notificationService = NotificationService();

  late Future<Map<String, dynamic>?> _userDetailsFuture;
  late Timer _timer;
  DateTime _currentTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _userDetailsFuture = _backendService.getCurrentUserDetails();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() => _currentTime = DateTime.now());
    });
  }

  void _logout() async {
    final reminderMaps = await _backendService.getMedicines();
    var notifStatus = await Permission.notification.request();

    if (notifStatus.isGranted) {
      // Jika user PUNYA pengingat
      if (reminderMaps.isNotEmpty) {
        await _notificationService.showInstantNotification(
          id: 888,
          title: '👋 Hai, kamu sudah melakukan langkah yang tepat!',
          body: 'Tunggu sampai alarm berbunyi, dan minum obatmu segera ya!',
        );
      }
      // Jika user TIDAK punya pengingat
      else {
        await _notificationService.showInstantNotification(
          id: 999,
          title: '💪 Jaga kesehatan itu penting lho!',
          body:
              'Anda belum menyetel pengingat. Pastikan kamu minum obat tepat waktu!',
        );
      }
    }

    await _backendService.logoutUser();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (ctx) => const LoginScreen()),
          (Route<dynamic> route) => false);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _navigateToEditProfile(Map<String, dynamic> currentUser) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (context) => EditProfileScreen(currentUser: currentUser)),
    );
    if (result == true && mounted) {
      setState(
          () => _userDetailsFuture = _backendService.getCurrentUserDetails());
    }
  }

  void _showSaranDialog() {
    const String saranDanKesanText = """
Saran:
Ketahuilah pak bahwa bagi saya pribadi tugas bapak ini sangatlah berat pak, jadi dimohon untuk dapat menyampaikan sedari awal apabila tugas ini akan diadakan pengumpulan dan dengan deadline yang jelas, agar dari kami terutama saya pun juga bisa mengerjakan tugas akhir ini secara manusiawi pak, dan untuk list tema mungkin bisa dipercepat lagi karna kemarin list tema baru diadakan di minggu kedua UTS dan tiba tiba setelah UTS itu sendiri sudah waktunya presentasi (bagi yang beriman kuat), sekian saran dari saya, semoga dapat diterima ya pak.

Kesan:
Sejujurnya, mata kuliah Pemrograman Aplikasi Mobile ini memberikan banyak warna baru buat saya, kadang saya seneng (karna selama pembuatan aplikasi, saya jadi banyak belajar dan asik juga), kadang saya gemes (terutama dengan kalimat "segampang... itu!!" dari pak bagus, kadang juga saya stres (terutama abis denger ketentuan tugas akhir), tapi terlepas dari semua lika liku yang udah berjalan kemarin, saya bersyukur karna mata kuliah ini membawa banyak pelajaran buat saya dan teman teman, mau bagaimanapun.. in end jadi juga kok aplikasi kami yang awalnya kami pun ga menyangka bisa atau ngga bikin aplikasi ini:)
Terimakasih banyak saya ucapkan kepada pak bagus karna selalu humble di setiap pertemuan nya sehingga kami juga enjoy berinteraksi dengan bapak walaupun jujur kadang gemes juga pak saya. Terimakasih juga pak karena tugas akhir ini, saya benar benar merasakan jam tidur saya dalam seminggu itu bisa dihitung dengan jari pak, tiap mau tidur seakan ada alarm di kepala ini yang mengatakan "kalo tidur project nya gabakal selesai lho bil". Tapi intinya tetap terimakasih banyak sebesar besarnya buat bapak, semoga sehat selalu, sehingga bisa membantai angkatan angkatan selanjutnya di tahun depan, marvelous.

Last:
Overall saya merasa sangat senang, karena aplikasi saya bisa selesai, kelasnya asik, dosennya seru, dan bisa menyelesaikan suatu aplikasi itu merupakan suatu kebanggan buat saya, dan intinya saya mendapatkan begitu banyak kesan dan pengalaman berharga dari mata kuliah ini.
Tapi pak, sepertinya saya tidak akan merindukan bapak, jadi silakan pak bisa menyapa adik adik kami saja di tahun depan ya pak. Namun, saya berdoa semoga mata kuliah Pemrograman Aplikasi Mobile di bawah bimbingan pak bagus bisa lebih gacor lagi kedepannya, dan semoga allah swt selalu meridhoi bapak dimanapun dan kapanpun.

"udah sangat terus terang nih pak, boleh dong nilai mantap nya hehe"

BISMILLAH, GOODBYE MOBILE.
""";
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              title: const Text('Saran dan Kesan'),
              content: const SingleChildScrollView(
                child: Text(
                  saranDanKesanText,
                  style: TextStyle(fontSize: 15, height: 1.5),
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Tutup')),
              ],
            ));
  }

  String _formatTime(DateTime time, int offset) =>
      DateFormat('HH:mm:ss').format(time.toUtc().add(Duration(hours: offset)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profil Saya")),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _userDetailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Gagal memuat data pengguna.'));
          }

          final user = snapshot.data!;

          return RefreshIndicator(
            onRefresh: () async => setState(() =>
                _userDetailsFuture = _backendService.getCurrentUserDetails()),
            child: ListView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
              children: [
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        if (user['photoPath'] != null &&
                            File(user['photoPath']).existsSync())
                          CircleAvatar(
                            radius: 55,
                            backgroundImage: MemoryImage(
                              File(user['photoPath']).readAsBytesSync(),
                            ),
                          )
                        else
                          const CircleAvatar(
                            radius: 55,
                            backgroundImage:
                                AssetImage('assets/images/default_avatar.png'),
                          ),
                        const SizedBox(height: 16),
                        Text(user['name'] ?? 'Nama Pengguna',
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Poppins')),
                        const SizedBox(height: 4),
                        Text(user['email'] ?? 'email@pengguna.com',
                            style: TextStyle(
                                fontSize: 16, color: Colors.grey[700])),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit Profil'),
                          onPressed: () => _navigateToEditProfile(user),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withOpacity(0.1),
                              foregroundColor:
                                  Theme.of(context).colorScheme.primary,
                              elevation: 0),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  child: Column(
                    children: [
                      _buildInfoTile(
                          Icons.badge_outlined, 'NIM', user['nim'] ?? '-'),
                      const Divider(height: 1, indent: 20, endIndent: 20),
                      _buildInfoTile(Icons.rocket_launch_outlined, 'Cita-cita',
                          user['hobby'] ?? '-'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Waktu Global',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Poppins')),
                        const SizedBox(height: 16),
                        _buildTimeZoneRow('WIB', _formatTime(_currentTime, 7)),
                        const Divider(),
                        _buildTimeZoneRow('WITA', _formatTime(_currentTime, 8)),
                        const Divider(),
                        _buildTimeZoneRow('WIT', _formatTime(_currentTime, 9)),
                        const Divider(),
                        _buildTimeZoneRow(
                            'London', _formatTime(_currentTime, 1)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 2,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  child: Column(
                    children: [
                      ListTile(
                          leading: const Icon(Icons.feedback_outlined),
                          title: const Text('Saran dan Kesan'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _showSaranDialog),
                      const Divider(height: 1, indent: 20, endIndent: 20),
                      ListTile(
                          leading:
                              Icon(Icons.logout, color: Colors.red.shade700),
                          title: Text('Logout',
                              style: TextStyle(color: Colors.red.shade700)),
                          onTap: _logout),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String subtitle) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 15)),
    );
  }

  Widget _buildTimeZoneRow(String zone, String time) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(zone, style: const TextStyle(fontSize: 16)),
          Text(time,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace')),
        ],
      ),
    );
  }
}
