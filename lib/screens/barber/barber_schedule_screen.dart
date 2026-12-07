import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';

/// ─────────────────────────────────────────────
///  CUTSPACE · Barber · Jadwal (Timeline)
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
  static const sage = Color(0xFF4F6B4A);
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

class BarberScheduleScreen extends StatefulWidget {
  const BarberScheduleScreen({super.key});

  @override
  State<BarberScheduleScreen> createState() => _BarberScheduleScreenState();
}

class _BarberScheduleScreenState extends State<BarberScheduleScreen> {
  late Future<List<dynamic>> _scheduleFuture;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  // ───────────── Logic (tidak diubah) ─────────────

  void _loadSchedule() {
    _scheduleFuture = SharedPreferences.getInstance().then((prefs) {
      final token = prefs.getString('token');
      return ApiService.getMySchedule(token: token!);
    });
  }

  Future<void> _updateStatus(int id, String status) async {
    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await ApiService.updateJobStatus(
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
        _loadSchedule();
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

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  static const _days = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
  ];

  String _dateKey(dynamic raw) {
    final text = raw.toString();
    return text.length >= 10 ? text.substring(0, 10) : text;
  }

  String _formatTime(dynamic raw) {
    final d = DateTime.tryParse(raw.toString());
    if (d == null) return '--:--';
    final l = d.toLocal();
    final hh = l.hour.toString().padLeft(2, '0');
    final mm = l.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String _dayLabel(String key) {
    final d = DateTime.tryParse(key);
    if (d == null) return key;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = target.difference(today).inDays;
    final full = '${_days[target.weekday - 1]}, ${target.day} ${_months[target.month - 1]} ${target.year}';
    if (diff == 0) return 'Hari ini · ${target.day} ${_months[target.month - 1]}';
    if (diff == 1) return 'Besok · ${target.day} ${_months[target.month - 1]}';
    return full;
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
        title: Text('Jadwal Barber', style: _t(18, FontWeight.w800, letterSpacing: -0.2)),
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
        future: _scheduleFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _C.ink, strokeWidth: 2.5),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final bookings = List<dynamic>.from(snapshot.data!)
            ..sort((a, b) =>
                a['bookingDate'].toString().compareTo(b['bookingDate'].toString()));

          final activeCount = bookings
              .where((b) => b['status'] == 'confirmed' || b['status'] == 'in_progress')
              .length;

          // Kelompokkan per tanggal (urutan tetap sesuai tanggal)
          final Map<String, List<dynamic>> grouped = {};
          for (final b in bookings) {
            grouped.putIfAbsent(_dateKey(b['bookingDate']), () => []).add(b);
          }

          final children = <Widget>[
            _buildSummary(bookings.length, activeCount),
            const SizedBox(height: 28),
          ];

          grouped.forEach((key, items) {
            children.add(_buildDayHeader(key, items.length));
            children.add(const SizedBox(height: 14));
            for (int i = 0; i < items.length; i++) {
              children.add(_buildTimelineItem(items[i], isLast: i == items.length - 1));
            }
            children.add(const SizedBox(height: 14));
          });

          return RefreshIndicator(
            color: _C.ink,
            backgroundColor: _C.paper,
            onRefresh: () async {
              setState(_loadSchedule);
              await _scheduleFuture.catchError((_) => <dynamic>[]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: children,
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummary(int total, int active) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2B22), _C.ink],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x4D241A14), blurRadius: 30, offset: Offset(0, 14)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0x26FFFCF7),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.event_available_rounded, color: _C.beige, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Perlu dikerjakan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(13, FontWeight.w500, color: const Color(0xCCFFFCF7)),
                ),
                const SizedBox(height: 4),
                Text(
                  '$active Pesanan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(26, FontWeight.w800, color: _C.paper, height: 1.1, letterSpacing: -0.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$total', style: _t(20, FontWeight.w800, color: _C.beige)),
              Text('total jadwal', style: _t(11, FontWeight.w400, color: const Color(0x99FFFCF7))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDayHeader(String key, int count) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _dayLabel(key),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(16, FontWeight.w800, letterSpacing: -0.2),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _C.beige,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text('$count jadwal', style: _t(11, FontWeight.w700, color: _C.mocha)),
        ),
      ],
    );
  }

  Widget _buildTimelineItem(dynamic booking, {required bool isLast}) {
    final String statusRaw = booking['status'].toString();
    final status = _statusStyle(statusRaw);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Jam
          SizedBox(
            width: 46,
            child: Padding(
              padding: const EdgeInsets.only(top: 17),
              child: Text(
                _formatTime(booking['bookingDate']),
                style: _t(13, FontWeight.w800, color: _C.mocha),
              ),
            ),
          ),
          // Rel timeline
          SizedBox(
            width: 26,
            child: Column(
              children: [
                const SizedBox(height: 20),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: status.foreground,
                    shape: BoxShape.circle,
                    border: Border.all(color: _C.cream, width: 3),
                    boxShadow: [
                      BoxShadow(color: status.background, blurRadius: 0, spreadRadius: 2),
                    ],
                  ),
                ),
                Expanded(
                  child: isLast
                      ? const SizedBox.shrink()
                      : Container(width: 2, color: _C.beige),
                ),
              ],
            ),
          ),
          // Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildScheduleCard(booking, statusRaw, status),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(dynamic booking, String statusRaw, _StatusStyle status) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(22),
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
                  style: _t(15, FontWeight.w800, letterSpacing: -0.2),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(color: _C.cream, shape: BoxShape.circle),
                child: const Icon(Icons.person_outline_rounded, size: 17, color: _C.mocha),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Customer ID: ${booking['customerId']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(13, FontWeight.w600, color: _C.mocha),
                ),
              ),
            ],
          ),

          if (statusRaw == 'confirmed') ...[
            const SizedBox(height: 16),
            _actionButton(
              label: 'Mulai Kerjakan',
              icon: Icons.play_arrow_rounded,
              color: _C.ink,
              shadowColor: const Color(0x40241A14),
              onPressed: () => _updateStatus(booking['id'], 'in_progress'),
            ),
          ],
          if (statusRaw == 'in_progress') ...[
            const SizedBox(height: 16),
            _actionButton(
              label: 'Selesai',
              icon: Icons.check_rounded,
              color: _C.sage,
              shadowColor: const Color(0x404F6B4A),
              onPressed: () => _updateStatus(booking['id'], 'completed'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required Color shadowColor,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: _isLoading
            ? null
            : [BoxShadow(color: shadowColor, blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _C.beige,
          disabledForegroundColor: _C.muted,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(14, FontWeight.w700, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return RefreshIndicator(
      color: _C.ink,
      backgroundColor: _C.paper,
      onRefresh: () async {
        setState(_loadSchedule);
        await _scheduleFuture.catchError((_) => <dynamic>[]);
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
              child: const Icon(Icons.event_busy_outlined, size: 36, color: _C.mocha),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Belum ada jadwal untuk Anda.',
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