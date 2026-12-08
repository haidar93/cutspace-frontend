import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart'; // profile_screen.dart berada di lib/screens/
import 'auth/login_screen.dart'; // sesuaikan jika folder login kamu berbeda

/// ─────────────────────────────────────────────
///  CUTSPACE · Profile Screen
///  Warm Minimalist + Dark Premium
/// ─────────────────────────────────────────────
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

/// Style input seragam untuk semua dialog
InputDecoration _fieldDecoration(String label, IconData icon, {String? errorText}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    labelText: label,
    errorText: errorText,
    labelStyle: _t(13, FontWeight.w500, color: _C.muted),
    floatingLabelStyle: _t(13, FontWeight.w700, color: _C.mocha),
    prefixIcon: Icon(icon, size: 20, color: _C.mocha),
    filled: true,
    fillColor: _C.cream,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: border(Colors.transparent, 0),
    enabledBorder: border(Colors.transparent, 0),
    focusedBorder: border(_C.ink, 1.4),
    errorBorder: border(_C.rose, 1),
    focusedErrorBorder: border(_C.rose, 1.4),
  );
}

ButtonStyle _primaryButton() => ElevatedButton.styleFrom(
      backgroundColor: _C.ink,
      foregroundColor: Colors.white,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );

class _MenuItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _MenuItem(this.icon, this.title, this.subtitle, this.onTap);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>> _meFuture;
  bool _isUploadingAvatar = false;
  int _avatarVersion = 0; // untuk cache-busting foto setelah upload

  @override
  void initState() {
    super.initState();
    _meFuture = _loadMe();
  }

  // ───────────── Logic API (tidak diubah) ─────────────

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
    setState(() {
      _meFuture = _loadMe();
    });
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return '-';
    final d = DateTime.tryParse(raw.toString());
    if (d == null) return '-';
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    final l = d.toLocal();
    return '${l.day} ${months[l.month - 1]} ${l.year}';
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _C.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Keluar dari akun?', style: _t(18, FontWeight.w800)),
        content: Text(
          'Kamu perlu login kembali untuk mengakses CUTSPACE.',
          style: _t(13, FontWeight.w400, color: _C.mocha, height: 1.5),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Batal', style: _t(14, FontWeight.w700, color: _C.mocha)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: _primaryButton().copyWith(backgroundColor: const WidgetStatePropertyAll(_C.rose)),
            child: Text('Keluar', style: _t(14, FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  // ── Ganti Foto Profil ──
  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Backend bisa membalas dengan format berbeda, jadi dicek beberapa kemungkinan.
  bool _isUploadSuccess(Map<String, dynamic> res) {
    if (res['success'] == true) return true;
    if (res['success'] == false || res['error'] != null) return false;
    if (res['avatarUrl'] != null ||
        res['avatar_url'] != null ||
        res['user'] != null ||
        res['data'] != null) {
      return true;
    }
    final msg = (res['message'] ?? '').toString().toLowerCase();
    return msg.contains('berhasil') ||
        msg.contains('diperbarui') ||
        msg.contains('success') ||
        msg.contains('updated');
  }

  Future<void> _pickAndUploadAvatar() async {
    if (_isUploadingAvatar) return;

    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
    } catch (e) {
      _showSnack('Gagal membuka galeri: $e');
      return;
    }
    if (picked == null) return; // user membatalkan

    setState(() => _isUploadingAvatar = true);

    try {
      // Flutter Web: baca sebagai bytes (bukan File/path)
      final Uint8List bytes = await picked.readAsBytes();
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        _showSnack('Ukuran foto maksimal 5 MB.');
        return;
      }
      final String fileName = picked.name.isNotEmpty ? picked.name : 'avatar.jpg';

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) {
        _showSnack('Sesi login tidak ditemukan.');
        return;
      }

      final res = await ApiService.uploadAvatar(
        token: token,
        imageBytes: bytes,
        fileName: fileName,
      );

      if (!mounted) return;
      if (_isUploadSuccess(res)) {
        _avatarVersion = DateTime.now().millisecondsSinceEpoch;
        _showSnack((res['message'] ?? 'Foto profil diperbarui').toString());
        _retry(); // refresh profil agar foto baru langsung muncul
      } else {
        _showSnack((res['message'] ?? 'Gagal mengunggah foto.').toString());
      }
    } catch (e) {
      _showSnack('Gagal mengunggah foto: $e');
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  // ── Edit Profile ──
  Future<void> _showEditProfileDialog(Map<String, dynamic> user) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => _EditProfileDialog(
        initialName: (user['name'] ?? '').toString(),
        initialPhone: (user['phone'] ?? '').toString(),
      ),
    );
    if (result == null) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (!mounted) return;
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi login tidak ditemukan.')),
      );
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Menyimpan...')));

    final res = await ApiService.updateProfile(
      token: token,
      name: result['name']!,
      phone: result['phone']!,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text((res['message'] ?? 'Profil diperbarui').toString())));
    _retry(); // Refresh profil
  }

  // ── Ubah Password (placeholder) ──
  void _showChangePasswordDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _C.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Ubah Password', style: _t(18, FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                obscureText: true,
                style: _t(14, FontWeight.w500),
                decoration: _fieldDecoration('Password Lama', Icons.lock_outline_rounded),
              ),
              const SizedBox(height: 14),
              TextField(
                obscureText: true,
                style: _t(14, FontWeight.w500),
                decoration: _fieldDecoration('Password Baru', Icons.lock_reset_rounded),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Batal', style: _t(14, FontWeight.w700, color: _C.mocha)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Fitur ubah password akan hadir di versi berikutnya')),
              );
            },
            style: _primaryButton(),
            child: Text('Simpan', style: _t(14, FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── Dialog info sederhana ──
  void _showInfoDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _C.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(title, style: _t(18, FontWeight.w800)),
        content: Text(content, style: _t(14, FontWeight.w400, color: _C.mocha, height: 1.5)),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            style: _primaryButton(),
            child: Text('Tutup', style: _t(14, FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ───────────── UI ─────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.cream,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _meFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: _C.ink, strokeWidth: 2.5));
          }

          final user = snapshot.hasData ? _extractUser(snapshot.data!) : null;
          if (user == null) {
            return _buildErrorState((snapshot.data?['message'] ?? 'Gagal memuat profil.').toString());
          }

          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOut,
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(offset: Offset(0, (1 - value) * 14), child: child),
            ),
            child: RefreshIndicator(
              color: _C.ink,
              backgroundColor: _C.paper,
              onRefresh: () async {
                await _retry();
                await _meFuture;
              },
              child: ListView(
                padding: EdgeInsets.zero,
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                children: [
                  _buildHeader(user),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoCard(user),
                        const SizedBox(height: 28),
                        Text('Pengaturan Akun', style: _t(17, FontWeight.w800, letterSpacing: -0.3)),
                        const SizedBox(height: 14),
                        _buildMenuCard(user),
                        const SizedBox(height: 28),
                        _buildLogoutButton(),
                        const SizedBox(height: 20),
                        Center(
                          child: Text(
                            'CUTSPACE v1.0.0',
                            style: _t(11, FontWeight.w500, color: _C.muted, letterSpacing: 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Header ──
  Widget _buildHeader(Map<String, dynamic> user) {
    final name = (user['name'] ?? 'Customer').toString();
    final email = (user['email'] ?? '-').toString();
    final role = _capitalize((user['role'] ?? 'customer').toString());
    final initial = name.trim().isEmpty ? '' : name.trim()[0].toUpperCase();
    final canPop = Navigator.of(context).canPop();

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2B22), _C.ink],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
        boxShadow: [BoxShadow(color: Color(0x40241A14), blurRadius: 30, offset: Offset(0, 14))],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
        child: Stack(
          children: [
            Positioned(
              right: -50,
              top: -40,
              child: Container(
                width: 190,
                height: 190,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x0FFFFCF7)),
              ),
            ),
            Positioned(
              left: -40,
              bottom: -60,
              child: Container(
                width: 150,
                height: 150,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x0AFFFCF7)),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
                child: Column(
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: canPop
                              ? Material(
                                  color: const Color(0x26FFFCF7),
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () => Navigator.of(context).maybePop(),
                                    child: const Icon(Icons.arrow_back_rounded, color: _C.paper, size: 20),
                                  ),
                                )
                              : null,
                        ),
                        Expanded(
                          child: Text(
                            'Profile',
                            textAlign: TextAlign.center,
                            style: _t(17, FontWeight.w800, color: _C.paper, letterSpacing: -0.2),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildAvatar(user, initial),
                    const SizedBox(height: 18),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: _t(24, FontWeight.w800, color: _C.paper, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: _t(13, FontWeight.w400, color: const Color(0xB3FFFCF7)),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0x1FFFFCF7),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: const Color(0x33FFFCF7)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_outlined, size: 14, color: _C.beige),
                          const SizedBox(width: 6),
                          Text(role, style: _t(12, FontWeight.w700, color: _C.beige)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Avatar (foto / inisial + tombol kamera) ──
  String? _resolveAvatarUrl(Map<String, dynamic> user) {
    final raw = (user['avatarUrl'] ?? user['avatar_url'] ?? '').toString().trim();
    if (raw.isEmpty) return null;

    var url = raw;
    if (!raw.startsWith('http')) {
      // path relatif dari backend, mis. /uploads/avatar.jpg
      final origin = ApiService.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
      url = '$origin${raw.startsWith('/') ? '' : '/'}$raw';
    }
    if (_avatarVersion > 0) {
      url = '$url${url.contains('?') ? '&' : '?'}v=$_avatarVersion';
    }
    return url;
  }

  Widget _buildAvatar(Map<String, dynamic> user, String initial) {
    final avatarUrl = _resolveAvatarUrl(user);

    Widget initialAvatar() => Container(
          color: _C.beige,
          alignment: Alignment.center,
          child: initial.isEmpty
              ? const Icon(Icons.person_rounded, color: _C.ink, size: 46)
              : Text(initial, style: _t(40, FontWeight.w800, color: _C.ink)),
        );

    return SizedBox(
      width: 108,
      height: 108,
      child: Stack(
        children: [
          GestureDetector(
            onTap: _isUploadingAvatar ? null : _pickAndUploadAvatar,
            child: Container(
              width: 108,
              height: 108,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _C.beige, width: 2),
              ),
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (avatarUrl != null)
                      Image.network(
                        avatarUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => initialAvatar(),
                        loadingBuilder: (context, child, progress) =>
                            progress == null ? child : initialAvatar(),
                      )
                    else
                      initialAvatar(),
                    if (_isUploadingAvatar)
                      Container(
                        color: const Color(0x99241A14),
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(color: _C.beige, strokeWidth: 2.5),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Material(
              color: _C.beige,
              shape: const CircleBorder(side: BorderSide(color: _C.ink, width: 3)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _isUploadingAvatar ? null : _pickAndUploadAvatar,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.photo_camera_rounded, size: 16, color: _C.ink),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Info card ──
  Widget _buildInfoCard(Map<String, dynamic> user) {
    final phoneRaw = (user['phone'] ?? '').toString();
    final phone = phoneRaw.isEmpty ? '-' : phoneRaw;
    final joined = _formatDate(user['createdAt'] ?? user['created_at']);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _C.beige),
        boxShadow: _softShadow,
      ),
      child: Column(
        children: [
          _infoRow(Icons.badge_outlined, 'Role', _capitalize((user['role'] ?? 'customer').toString())),
          const Divider(height: 1, color: _C.beige),
          _infoRow(Icons.phone_outlined, 'Nomor HP', phone),
          const Divider(height: 1, color: _C.beige),
          _infoRow(Icons.calendar_month_rounded, 'Bergabung sejak', joined),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String caption, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: _C.cream, shape: BoxShape.circle),
            child: Icon(icon, size: 19, color: _C.mocha),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(caption, style: _t(11, FontWeight.w500, color: _C.muted)),
                const SizedBox(height: 2),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(14, FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Menu ──
  Widget _buildMenuCard(Map<String, dynamic> user) {
    final menus = <_MenuItem>[
      _MenuItem(Icons.person_outline_rounded, 'Edit Profile', 'Ubah nama dan nomor HP',
          () => _showEditProfileDialog(user)),
      _MenuItem(Icons.lock_outline_rounded, 'Ubah Password', 'Perbarui keamanan akun',
          _showChangePasswordDialog),
      _MenuItem(Icons.notifications_none_rounded, 'Notifikasi', 'Atur pemberitahuan',
          () => _showInfoDialog('Notifikasi', 'Belum ada notifikasi baru saat ini.')),
      _MenuItem(Icons.help_outline_rounded, 'Bantuan & Dukungan', 'Hubungi tim CUTSPACE',
          () => _showInfoDialog('Bantuan', 'WhatsApp: 0812-3456-7890\nEmail: support@cutspace.com')),
      _MenuItem(Icons.info_outline_rounded, 'Tentang CUTSPACE', 'Versi 1.0.0',
          () => _showInfoDialog('Tentang',
              'CUTSPACE v1.0.0\nAplikasi Manajemen Barbershop.\nDibuat untuk ASAS SMK Taruna Bhakti.')),
    ];

    return Container(
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _C.beige),
        boxShadow: _softShadow,
      ),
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
                    splashColor: _C.beige.withValues(alpha: 0.6),
                    highlightColor: _C.cream,
                    onTap: item.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(color: _C.cream, borderRadius: BorderRadius.circular(14)),
                            child: Icon(item.icon, size: 20, color: _C.ink),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.title,
                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(14, FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(item.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(11, FontWeight.w400, color: _C.muted)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: _C.muted, size: 22),
                        ],
                      ),
                    ),
                  ),
                  if (i != menus.length - 1)
                    const Divider(height: 1, indent: 76, endIndent: 20, color: _C.beige),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  // ── Logout ──
  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Material(
        color: _C.roseSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _C.roseBorder),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          splashColor: _C.rose.withValues(alpha: 0.12),
          highlightColor: _C.rose.withValues(alpha: 0.06),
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

  // ── Error ──
  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: _C.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _C.beige),
                boxShadow: _softShadow,
              ),
              child: const Icon(Icons.person_off_outlined, size: 36, color: _C.mocha),
            ),
            const SizedBox(height: 20),
            Text(message, textAlign: TextAlign.center, style: _t(14, FontWeight.w600, color: _C.mocha)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _retry,
              style: _primaryButton(),
              child: Text('Coba lagi', style: _t(14, FontWeight.w700, color: Colors.white)),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _confirmLogout,
              child: Text('Logout', style: _t(13, FontWeight.w700, color: _C.rose)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog Edit Profile (memiliki controller sendiri agar aman di-dispose)
class _EditProfileDialog extends StatefulWidget {
  final String initialName;
  final String initialPhone;

  const _EditProfileDialog({required this.initialName, required this.initialPhone});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _phoneController = TextEditingController(text: widget.initialPhone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Nama tidak boleh kosong');
      return;
    }
    Navigator.pop(context, {'name': name, 'phone': _phoneController.text.trim()});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _C.paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('Edit Profil', style: _t(18, FontWeight.w800)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              style: _t(14, FontWeight.w500),
              textCapitalization: TextCapitalization.words,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
              decoration: _fieldDecoration('Nama Lengkap', Icons.person_outline_rounded,
                  errorText: _nameError),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _phoneController,
              style: _t(14, FontWeight.w500),
              keyboardType: TextInputType.phone,
              decoration: _fieldDecoration('Nomor HP', Icons.phone_outlined),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Batal', style: _t(14, FontWeight.w700, color: _C.mocha)),
        ),
        ElevatedButton(
          onPressed: _save,
          style: _primaryButton(),
          child: Text('Simpan', style: _t(14, FontWeight.w700, color: Colors.white)),
        ),
      ],
    );
  }
}