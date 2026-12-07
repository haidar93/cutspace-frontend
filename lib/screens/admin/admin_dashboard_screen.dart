import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';
import 'admin_revenue_card.dart';

/// ─────────────────────────────────────────────
///  CUTSPACE · Admin Dashboard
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

class _StatusStyle {
  final String label;
  final Color background;
  final Color foreground;
  const _StatusStyle(this.label, this.background, this.foreground);
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<List<dynamic>> _bookingsFuture;

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  // ───────────── Logic (tidak diubah) ─────────────
  void _loadBookings() {
    _bookingsFuture = SharedPreferences.getInstance().then((prefs) {
      final token = prefs.getString('token');
      return ApiService.getAllBookings(token: token!);
    });
  }

  // ───────────── Helpers ─────────────

  _StatusStyle _statusStyle(String status) {
    switch (status) {
      case 'pending':
        return const _StatusStyle('Pending', Color(0xFFF6E8C9), Color(0xFF8A6A1F));
      case 'confirmed':
        return const _StatusStyle('Confirmed', Color(0xFFDCE6EE), Color(0xFF3F5F7A));
      case 'in_progress':
        return const _StatusStyle('In Progress', Color(0xFFE6DFEC), Color(0xFF6B5580));
      case 'completed':
        return const _StatusStyle('Completed', Color(0xFFDDE8D9), Color(0xFF4F6B4A));
      case 'cancelled':
        return const _StatusStyle('Cancelled', Color(0xFFF1DAD5), Color(0xFF8E4A40));
      case 'rejected':
        return const _StatusStyle('Rejected', Color(0xFFEBD5D8), Color(0xFF86434F));
      default:
        return _StatusStyle(status.isEmpty ? '-' : status, _C.beige, _C.mocha);
    }
  }

  String _formatPrice(dynamic value) {
    final n = num.tryParse(value.toString());
    if (n == null) return value.toString();
    final s = n.round().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  String _formatDate(dynamic raw) {
    final text = raw.toString();
    final parsed = DateTime.tryParse(text);
    if (parsed == null) {
      return text.length >= 10 ? text.substring(0, 10) : text;
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final d = parsed.toLocal();
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  // ───────────── UI ─────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.cream,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text('Dashboard Admin', style: _t(18, FontWeight.w800, letterSpacing: -0.2)),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _bookingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _C.ink, strokeWidth: 2.5),
            );
          }

          final bookings = snapshot.data ?? [];
          int totalRevenue = 0;
          int totalCompleted = 0;

          for (var b in bookings) {
            if (b['status'] == 'completed') {
              totalCompleted++;
              totalRevenue += int.parse(b['totalPrice'].toString());
            }
          }

          final pendingCount = bookings.where((b) => b['status'] == 'pending').length;

          // Booking terbaru: urut berdasarkan tanggal (terbaru dulu), ambil 3
          final recent = List<dynamic>.from(bookings)
            ..sort((a, b) =>
                b['bookingDate'].toString().compareTo(a['bookingDate'].toString()));
          final recentTop = recent.take(3).toList();

          return RefreshIndicator(
            color: _C.ink,
            backgroundColor: _C.paper,
            onRefresh: () async {
              setState(_loadBookings);
              await _bookingsFuture.catchError((_) => <dynamic>[]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [
                // Kartu Pendapatan
                AdminRevenueCard(
                  totalRevenue: totalRevenue,
                  label: 'Total Pendapatan (Selesai)',
                  caption: '$totalCompleted booking selesai',
                ),
                const SizedBox(height: 20),

                // Statistik
                Row(
                  children: [
                    Expanded(
                      child: _statTile(
                        icon: Icons.check_circle_outline_rounded,
                        iconBg: const Color(0xFFDDE8D9),
                        iconColor: const Color(0xFF4F6B4A),
                        value: '$totalCompleted',
                        label: 'Booking Selesai',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _statTile(
                        icon: Icons.hourglass_top_rounded,
                        iconBg: const Color(0xFFF6E8C9),
                        iconColor: const Color(0xFF8A6A1F),
                        value: '$pendingCount',
                        label: 'Menunggu',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Booking terbaru
                Text('Booking Terbaru', style: _t(18, FontWeight.w800, letterSpacing: -0.3)),
                const SizedBox(height: 4),
                Text(
                  '${bookings.length} total booking',
                  style: _t(12, FontWeight.w400, color: _C.muted),
                ),
                const SizedBox(height: 16),
                if (recentTop.isEmpty)
                  _buildEmptyRecent()
                else
                  ...recentTop.map(_buildRecentItem),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _C.beige, width: 1),
        boxShadow: _softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(28, FontWeight.w800, height: 1.1, letterSpacing: -0.6),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(12, FontWeight.w500, color: _C.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentItem(dynamic booking) {
    final status = _statusStyle(booking['status'].toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.beige, width: 1),
        boxShadow: _softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _C.ink,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.content_cut, color: _C.cream, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Booking #${booking['id']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(14, FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatDate(booking['bookingDate']),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12, FontWeight.w400, color: _C.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Rp ${_formatPrice(booking['totalPrice'])}',
                maxLines: 1,
                style: _t(13, FontWeight.w800, color: _C.mocha),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: status.background,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  status.label,
                  style: _t(11, FontWeight.w700, color: status.foreground),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyRecent() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.beige, width: 1),
      ),
      child: Text(
        'Belum ada data booking.',
        textAlign: TextAlign.center,
        style: _t(13, FontWeight.w500, color: _C.mocha),
      ),
    );
  }
}