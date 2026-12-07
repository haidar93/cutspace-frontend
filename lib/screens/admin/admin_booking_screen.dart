import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';

/// ─────────────────────────────────────────────
///  CUTSPACE · Admin · Kelola Booking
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

class AdminBookingScreen extends StatefulWidget {
  const AdminBookingScreen({super.key});

  @override
  State<AdminBookingScreen> createState() => _AdminBookingScreenState();
}

class _AdminBookingScreenState extends State<AdminBookingScreen> {
  late Future<List<dynamic>> _bookingsFuture;
  bool _isLoading = false;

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

  Future<void> _updateStatus(int id, String status) async {
    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await ApiService.updateBookingStatus(
      token: token!,
      bookingId: id,
      status: status,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response['message'] ?? 'Status diperbarui')),
      );
      setState(() {
        _isLoading = false;
        _loadBookings(); // Refresh data
      });
    }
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
        title: Text('Kelola Booking', style: _t(18, FontWeight.w800, letterSpacing: -0.2)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: _isLoading
              ? const LinearProgressIndicator(
                  minHeight: 3,
                  color: _C.ink,
                  backgroundColor: _C.beige,
                )
              : const SizedBox(height: 3),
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
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final bookings = snapshot.data!;
          final pendingCount =
              bookings.where((b) => b['status'] == 'pending').length;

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
              itemCount: bookings.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildSummary(bookings.length, pendingCount);
                }
                return _buildBookingCard(bookings[index - 1]);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummary(int total, int pending) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          Expanded(
            child: _summaryTile(
              icon: Icons.receipt_long_outlined,
              value: '$total',
              label: 'Total Booking',
              dark: false,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _summaryTile(
              icon: Icons.hourglass_top_rounded,
              value: '$pending',
              label: 'Menunggu',
              dark: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryTile({
    required IconData icon,
    required String value,
    required String label,
    required bool dark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? _C.ink : _C.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: dark ? _C.ink : _C.beige, width: 1),
        boxShadow: _softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: dark ? const Color(0x26FFFCF7) : _C.cream,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: dark ? _C.beige : _C.mocha),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(22, FontWeight.w800,
                      color: dark ? _C.paper : _C.ink, height: 1.1),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(11, FontWeight.w500,
                      color: dark ? const Color(0xB3FFFCF7) : _C.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(dynamic booking) {
    final String statusRaw = booking['status'].toString();
    final status = _statusStyle(statusRaw);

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
          Row(
            children: [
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
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _idChip(Icons.person_outline_rounded, 'Customer ${booking['customerId']}'),
              _idChip(Icons.content_cut, 'Barber ${booking['barberId']}'),
            ],
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: _C.beige),
          const SizedBox(height: 16),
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

          // Aksi hanya untuk booking pending
          if (statusRaw == 'pending') ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: _isLoading
                          ? null
                          : () => _updateStatus(booking['id'], 'rejected'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _C.rose,
                        backgroundColor: const Color(0xFFFBF1EE),
                        side: const BorderSide(color: Color(0xFFE8C9C2), width: 1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.close_rounded, size: 18),
                          const SizedBox(width: 6),
                          Text('Tolak', style: _t(14, FontWeight.w700, color: _C.rose)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: _isLoading
                          ? null
                          : const [
                              BoxShadow(
                                color: Color(0x40241A14),
                                blurRadius: 18,
                                offset: Offset(0, 8),
                              ),
                            ],
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading
                          ? null
                          : () => _updateStatus(booking['id'], 'confirmed'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _C.ink,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: _C.beige,
                        disabledForegroundColor: _C.muted,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_rounded, size: 18),
                          const SizedBox(width: 6),
                          Text('Setujui', style: _t(14, FontWeight.w700, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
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
            decoration: BoxDecoration(color: status.foreground, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(status.label, style: _t(12, FontWeight.w700, color: status.foreground)),
        ],
      ),
    );
  }

  Widget _idChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: _C.cream,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _C.mocha),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _t(12, FontWeight.w600, color: _C.mocha),
            ),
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
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(color: _C.cream, shape: BoxShape.circle),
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
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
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
              child: const Icon(Icons.event_note_outlined, size: 36, color: _C.mocha),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Belum ada data booking.',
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