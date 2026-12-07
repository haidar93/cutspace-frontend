import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';

/// ─────────────────────────────────────────────
///  CUTSPACE · Booking History Screen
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

/// Warna pastel elegan untuk badge status
class _StatusStyle {
  final String label;
  final Color background;
  final Color foreground;
  const _StatusStyle(this.label, this.background, this.foreground);
}

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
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
      return ApiService.getMyBookings(token: token!);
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
        return _StatusStyle(
          status.isEmpty ? '-' : status,
          _C.beige,
          _C.mocha,
        );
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

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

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
        iconTheme: const IconThemeData(color: _C.ink),
        title: Text(
          'Riwayat Pemesanan',
          style: _t(18, FontWeight.w800, letterSpacing: -0.2),
        ),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _bookingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _C.ink, strokeWidth: 2.5),
            );
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final bookings = snapshot.data!;

          return RefreshIndicator(
            color: _C.ink,
            backgroundColor: _C.paper,
            onRefresh: () async {
              setState(_loadBookings);
              await _bookingsFuture.catchError((_) => <dynamic>[]);
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              itemCount: bookings.length,
              itemBuilder: (context, index) => _buildBookingCard(bookings[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBookingCard(dynamic booking) {
    final status = _statusStyle(booking['status'].toString());
    final payment = _capitalize(booking['paymentMethod'].toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
          // Header: ikon + ID + badge status
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _C.ink,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.content_cut, color: _C.cream, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Booking #${booking['id']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(16, FontWeight.w800, letterSpacing: -0.2),
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(status),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: _C.beige),
          const SizedBox(height: 18),

          // Info: tanggal & total harga
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _infoTile(
                  icon: Icons.calendar_month_rounded,
                  caption: 'Tanggal',
                  value: _formatDate(booking['bookingDate']),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _infoTile(
                  icon: Icons.payments_outlined,
                  caption: 'Total',
                  value: 'Rp ${_formatPrice(booking['totalPrice'])}',
                  emphasize: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Metode pembayaran
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _C.cream,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_balance_wallet_outlined,
                    size: 14, color: _C.mocha),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    payment,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(12, FontWeight.w700, color: _C.mocha),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(_StatusStyle status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: status.foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: _t(12, FontWeight.w700, color: status.foreground),
          ),
        ],
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String caption,
    required String value,
    bool emphasize = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: _C.cream,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: _C.mocha),
        ),
        const SizedBox(width: 10),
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
                style: _t(
                  14,
                  emphasize ? FontWeight.w800 : FontWeight.w700,
                  color: emphasize ? _C.mocha : _C.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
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
        padding: const EdgeInsets.symmetric(horizontal: 24),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: _C.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _C.beige, width: 1),
                boxShadow: _softShadow,
              ),
              child: const Icon(Icons.receipt_long_outlined, size: 36, color: _C.mocha),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Belum ada riwayat pemesanan.',
            textAlign: TextAlign.center,
            style: _t(15, FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Tarik ke bawah untuk memuat ulang.',
            textAlign: TextAlign.center,
            style: _t(12, FontWeight.w400, color: _C.muted),
          ),
        ],
      ),
    );
  }
}