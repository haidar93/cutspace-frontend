import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// PERBAIKAN PATH IMPORT
import '../../services/api_service.dart'; 
import 'auth/login_screen.dart'; 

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

TextStyle _t(
  double size,
  FontWeight weight, {
  Color color = _C.ink,
  double? height,
  double? letterSpacing,
}) {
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

class _MenuItem {
  final IconData icon;
  final String title;
  final String subtitle;
  const _MenuItem(this.icon, this.title, this.subtitle);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>> _meFuture;

  static const List<_MenuItem> _menus = [
    _MenuItem(Icons.person_outline_rounded, 'Edit Profile', 'Ubah nama dan nomor HP'),
    _MenuItem(Icons.lock_outline_rounded, 'Ubah Password', 'Perbarui keamanan akun'),
    _MenuItem(Icons.notifications_none_rounded, 'Notifikasi', 'Atur pemberitahuan'),
    _MenuItem(Icons.help_outline_rounded, 'Bantuan & Dukungan', 'Hubungi tim CUTSPACE'),
    _MenuItem(Icons.info_outline_rounded, 'Tentang CUTSPACE', 'Versi 1.0.0'),
  ];

  @override
  void initState() {
    super.initState();
    _meFuture = _loadMe();
  }

  // ───────────── Data ─────────────

  Future<Map<String, dynamic>> _loadMe() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) {
      return {'message': 'Sesi login tidak ditemukan.'};
    }
    return ApiService.getMe(token: token);
  }

  /// Backend bisa membungkus user di 'user', 'data', atau langsung di root.
  Map<String, dynamic>? _extractUser(Map<String, dynamic> res) {
    final candidate = res['user'] ?? res['data'] ?? res;
    if (candidate is Map && (candidate['email'] != null || candidate['name'] != null)) {
      return Map<String, dynamic>.from(candidate);
    }
    return null;
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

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

  Future<void> _retry() async {
    setState(() {
      _meFuture = _loadMe();
    });
  }

  // ───────────── Actions ─────────────

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$feature segera hadir.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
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
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.rose,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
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

  // ───────────── UI ─────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.cream,
      body: FutureBuilder<Map<String, dynamic>>(
        future: _meFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _C.ink, strokeWidth: 2.5),
            );
          }

          final user = snapshot.hasData ? _extractUser(snapshot.data!) : null;
          if (user == null) {
            return _buildErrorState(
              (snapshot.data?['message'] ?? 'Gagal memuat profil.').toString(),
            );
          }

          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOut,
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, (1 - value) * 14),
                child: child,
              ),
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
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                children: [
                  _buildHeader(user),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoCard(user),
                        const SizedBox(height: 28),
                        Text('Pengaturan Akun',
                            style: _t(17, FontWeight.w800, letterSpacing: -0.3)),
                        const SizedBox(height: 14),
                        _buildMenuCard(),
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
        boxShadow: [
          BoxShadow(color: Color(0x40241A14), blurRadius: 30, offset: Offset(0, 14)),
        ],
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
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x0FFFFCF7),
                ),
              ),
            ),
            Positioned(
              left: -40,
              bottom: -60,
              child: Container(
                width: 150,
                height: 150,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x0AFFFCF7),
                ),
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
                                    child: const Icon(Icons.arrow_back_rounded,
                                        color: _C.paper, size: 20),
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
                    Container(
                      width: 108,
                      height: 108,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _C.beige, width: 2),
                      ),
                      child: CircleAvatar(
                        backgroundColor: _C.beige,
                        child: initial.isEmpty
                            ? const Icon(Icons.person_rounded, color: _C.ink, size: 46)
                            : Text(
                                initial,
                                style: _t(40, FontWeight.w800, color: _C.ink),
                              ),
                      ),
                    ),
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
                        border: Border.all(color: const Color(0x33FFFCF7), width: 1),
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

  // ── Info card ──
  Widget _buildInfoCard(Map<String, dynamic> user) {
    final role = _capitalize((user['role'] ?? 'customer').toString());
    final phoneRaw = (user['phone'] ?? '').toString();
    final phone = phoneRaw.isEmpty ? '-' : phoneRaw;
    final joined = _formatDate(user['createdAt'] ?? user['created_at']);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _C.beige, width: 1),
        boxShadow: _softShadow,
      ),
      child: Column(
        children: [
          _infoRow(Icons.badge_outlined, 'Role', role),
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
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(14, FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Menu ──
  Widget _buildMenuCard() {
    return Container(
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _C.beige, width: 1),
        boxShadow: _softShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: Colors.transparent,
          child: Column(
            children: List.generate(_menus.length, (i) {
              final item = _menus[i];
              return Column(
                children: [
                  InkWell(
                    splashColor: _C.beige.withValues(alpha: 0.6),
                    highlightColor: _C.cream,
                    onTap: () => _comingSoon(item.title),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: _C.cream,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(item.icon, size: 20, color: _C.ink),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(14, FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _t(11, FontWeight.w400, color: _C.muted),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: _C.muted, size: 22),
                        ],
                      ),
                    ),
                  ),
                  if (i != _menus.length - 1)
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
          side: const BorderSide(color: _C.roseBorder, width: 1),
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
                border: Border.all(color: _C.beige, width: 1),
                boxShadow: _softShadow,
              ),
              child: const Icon(Icons.person_off_outlined, size: 36, color: _C.mocha),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _t(14, FontWeight.w600, color: _C.mocha),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _retry,
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.ink,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text('Coba lagi', style: _t(14, FontWeight.w700, color: Colors.white)),
            ),
            const SizedBox(height: 12),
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