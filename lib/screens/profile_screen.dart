import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';
import 'auth/login_screen.dart';

class _C {
  static const cream = Color(0xFFF7F1E8);
  static const ink = Color(0xFF241A14);
  static const beige = Color(0xFFE9DED0);
  static const paper = Color(0xFFFFFCF7);
  static const mocha = Color(0xFF6D4C41);
  static const muted = Color(0xFF9A8F85);
  static const shadow = Color(0x14241A14);
  static const rose = Color(0xFF8E4A40);
  static const roseSoft = Color(0xFFFBF1EE);
  static const roseBorder = Color(0xFFE8C9C2);
}

TextStyle _t(double size, FontWeight weight, {Color color = _C.ink, double? height, double? letterSpacing}) {
  return GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

const List<BoxShadow> _softShadow = [
  BoxShadow(color: _C.shadow, blurRadius: 28, offset: Offset(0, 10)),
];

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>> _meFuture;

  @override
  void initState() {
    super.initState();
    _meFuture = _loadMe();
  }

  Future<Map<String, dynamic>> _loadMe() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return {'message': 'Sesi login tidak ditemukan.'};
    return ApiService.getMe(token: token);
  }

  Map<String, dynamic>? _extractUser(Map<String, dynamic> res) {
    final candidate = res['user'] ?? res['data'] ?? res;
    if (candidate is Map && (candidate['email'] != null || candidate['name'] != null)) {
      return Map<String, dynamic>.from(candidate);
    }
    return null;
  }

  String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

  Future<void> _retry() async {
    setState(() { _meFuture = _loadMe(); });
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _C.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Keluar dari akun?', style: _t(18, FontWeight.w800)),
        content: Text('Kamu perlu login kembali untuk mengakses CUTSPACE.', style: _t(13, FontWeight.w400, color: _C.mocha)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text('Batal', style: _t(14, FontWeight.w700, color: _C.mocha))),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: _C.rose),
            child: Text('Keluar', style: _t(14, FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
  }

  // ── FITUR EDIT PROFILE ──
  void _showEditProfileDialog(Map<String, dynamic> user) {
    final nameController = TextEditingController(text: user['name']);
    final phoneController = TextEditingController(text: user['phone'] ?? '');
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _C.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Edit Profil', style: _t(18, FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
            const SizedBox(height: 16),
            TextField(controller: phoneController, decoration: const InputDecoration(labelText: 'Nomor HP'), keyboardType: TextInputType.phone),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text('Batal', style: _t(14, FontWeight.w700, color: _C.mocha))),
          ElevatedButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              final token = prefs.getString('token');
              Navigator.pop(dialogContext); // Tutup dialog
              
              // Tampilkan loading sederhana (opsional)
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Menyimpan...')));

              final res = await ApiService.updateProfile(token: token!, name: nameController.text, phone: phoneController.text);
              
              if (mounted) {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? 'Profil diperbarui')));
                _retry(); // Refresh profil
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: _C.ink),
            child: Text('Simpan', style: _t(14, FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── FITUR UBAH PASSWORD ──
  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _C.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Ubah Password', style: _t(18, FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(decoration: const InputDecoration(labelText: 'Password Lama'), obscureText: true),
            const SizedBox(height: 16),
            TextField(decoration: const InputDecoration(labelText: 'Password Baru'), obscureText: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text('Batal', style: _t(14, FontWeight.w700, color: _C.mocha))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fitur ubah password akan hadir di versi berikutnya')));
            },
            style: ElevatedButton.styleFrom(backgroundColor: _C.ink),
            child: Text('Simpan', style: _t(14, FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── DIALOG INFO SEDERHANA ──
  void _showInfoDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _C.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(title, style: _t(18, FontWeight.w800)),
        content: Text(content, style: _t(14, FontWeight.w400, color: _C.mocha, height: 1.5)),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext), 
            style: ElevatedButton.styleFrom(backgroundColor: _C.ink),
            child: Text('Tutup', style: _t(14, FontWeight.w700, color: Colors.white))
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.cream,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _meFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: _C.ink));
          final user = snapshot.hasData ? _extractUser(snapshot.data!) : null;
          if (user == null) return Center(child: Text('Gagal memuat profil.'));

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _buildHeader(user),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoCard(user),
                    const SizedBox(height: 28),
                    Text('Pengaturan Akun', style: _t(17, FontWeight.w800)),
                    const SizedBox(height: 14),
                    _buildMenuCard(user),
                    const SizedBox(height: 28),
                    _buildLogoutButton(),
                    const SizedBox(height: 20),
                    Center(child: Text('CUTSPACE v1.0.0', style: _t(11, FontWeight.w500, color: _C.muted))),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(Map<String, dynamic> user) {
    final name = (user['name'] ?? 'Customer').toString();
    final email = (user['email'] ?? '-').toString();
    final role = _capitalize((user['role'] ?? 'customer').toString());
    final initial = name.trim().isEmpty ? '' : name.trim()[0].toUpperCase();

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF3A2B22), _C.ink]),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
        boxShadow: [BoxShadow(color: Color(0x40241A14), blurRadius: 30, offset: Offset(0, 14))],
      ),
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 36),
      child: Column(
        children: [
          Container(
            width: 108, height: 108,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _C.beige, width: 2)),
            child: CircleAvatar(
              backgroundColor: _C.beige,
              child: initial.isEmpty ? const Icon(Icons.person_rounded, color: _C.ink, size: 46) : Text(initial, style: _t(40, FontWeight.w800, color: _C.ink)),
            ),
          ),
          const SizedBox(height: 18),
          Text(name, style: _t(24, FontWeight.w800, color: _C.paper)),
          Text(email, style: _t(13, FontWeight.w400, color: const Color(0xB3FFFCF7))),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(color: const Color(0x1FFFFCF7), borderRadius: BorderRadius.circular(30)),
            child: Text(role, style: _t(12, FontWeight.w700, color: _C.beige)),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(Map<String, dynamic> user) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(color: _C.paper, borderRadius: BorderRadius.circular(24), border: Border.all(color: _C.beige), boxShadow: _softShadow),
      child: Column(
        children: [
          _infoRow(Icons.badge_outlined, 'Role', _capitalize((user['role'] ?? 'customer').toString())),
          const Divider(height: 1, color: _C.beige),
          _infoRow(Icons.phone_outlined, 'Nomor HP', (user['phone'] ?? '-').toString()),
          const Divider(height: 1, color: _C.beige),
          _infoRow(Icons.calendar_month_rounded, 'Bergabung sejak', '24 November 2026'), // Placeholder tanggal
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String caption, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(width: 40, height: 40, decoration: const BoxDecoration(color: _C.cream, shape: BoxShape.circle), child: Icon(icon, size: 19, color: _C.mocha)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(caption, style: _t(11, FontWeight.w500, color: _C.muted)),
                Text(value, style: _t(14, FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(Map<String, dynamic> user) {
    final menus = [
      {'icon': Icons.person_outline_rounded, 'title': 'Edit Profile', 'subtitle': 'Ubah nama dan nomor HP', 'action': () => _showEditProfileDialog(user)},
      {'icon': Icons.lock_outline_rounded, 'title': 'Ubah Password', 'subtitle': 'Perbarui keamanan akun', 'action': _showChangePasswordDialog},
      {'icon': Icons.notifications_none_rounded, 'title': 'Notifikasi', 'subtitle': 'Atur pemberitahuan', 'action': () => _showInfoDialog('Notifikasi', 'Belum ada notifikasi baru saat ini.')},
      {'icon': Icons.help_outline_rounded, 'title': 'Bantuan & Dukungan', 'subtitle': 'Hubungi tim CUTSPACE', 'action': () => _showInfoDialog('Bantuan', 'WhatsApp: 0812-3456-7890\nEmail: support@cutspace.com')},
      {'icon': Icons.info_outline_rounded, 'title': 'Tentang CUTSPACE', 'subtitle': 'Versi 1.0.0', 'action': () => _showInfoDialog('Tentang', 'CUTSPACE v1.0.0\nAplikasi Manajemen Barbershop.\nDibuat untuk ASAS SMK Taruna Bhakti.')},
    ];

    return Container(
      decoration: BoxDecoration(color: _C.paper, borderRadius: BorderRadius.circular(24), border: Border.all(color: _C.beige), boxShadow: _softShadow),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: Colors.transparent,
          child: Column(
            children: List.generate(menus.length, (i) {
              final item = menus[i];
              return Column(
                children: [
                  InkWell(
                    onTap: item['action'] as VoidCallback,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      child: Row(
                        children: [
                          Container(width: 42, height: 42, decoration: BoxDecoration(color: _C.cream, borderRadius: BorderRadius.circular(14)), child: Icon(item['icon'] as IconData, size: 20, color: _C.ink)),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['title'] as String, style: _t(14, FontWeight.w700)),
                                Text(item['subtitle'] as String, style: _t(11, FontWeight.w400, color: _C.muted)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: _C.muted, size: 22),
                        ],
                      ),
                    ),
                  ),
                  if (i != menus.length - 1) const Divider(height: 1, indent: 76, endIndent: 20, color: _C.beige),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Material(
        color: _C.roseSoft,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: _C.roseBorder)),
        child: InkWell(
          onTap: _confirmLogout,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout_rounded, color: _C.rose, size: 20),
              const SizedBox(width: 10),
              Text('Logout', style: _t(15, FontWeight.w800, color: _C.rose)),
            ],
          ),
        ),
      ),
    );
  }
}