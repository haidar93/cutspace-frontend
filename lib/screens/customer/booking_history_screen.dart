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
  int? _cancellingId; // id booking yang sedang dibatalkan

  // Booking yang disembunyikan dari riwayat (hanya lokal, tidak menyentuh API)
  static const String _hiddenKey = 'hidden_booking_ids';
  final Set<int> _hiddenIds = {};

  @override
  void initState() {
    super.initState();
    _loadBookings();
    _loadHiddenIds();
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

  // ───────────── Batalkan Pesanan ─────────────

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _cancelBooking(dynamic booking) async {
    if (_cancellingId != null) return;

    final id = int.tryParse(booking['id'].toString());
    if (id == null) {
      _showSnack('ID booking tidak valid.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _C.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Batalkan pesanan?', style: _t(18, FontWeight.w800)),
        content: Text(
          'Booking #$id akan dibatalkan dan tidak bisa dikembalikan.',
          style: _t(13, FontWeight.w400, color: _C.mocha, height: 1.5),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Kembali', style: _t(14, FontWeight.w700, color: _C.mocha)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.rose,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text('Ya, Batalkan', style: _t(14, FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancellingId = id);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) {
        _showSnack('Sesi login tidak ditemukan.');
        return;
      }

      final res = await ApiService.cancelBooking(token: token, bookingId: id);
      if (!mounted) return;
      _showSnack((res['message'] ?? 'Pesanan dibatalkan').toString());
      setState(_loadBookings); // muat ulang agar status terbaru tampil
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) setState(() => _cancellingId = null);
    }
  }

  // ───────────── Hapus dari Riwayat (lokal saja) ─────────────

  Future<void> _loadHiddenIds() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_hiddenKey) ?? [];
    if (!mounted) return;
    setState(() {
      _hiddenIds
        ..clear()
        ..addAll(saved.map(int.tryParse).whereType<int>());
    });
  }

  Future<void> _removeFromHistory(dynamic booking) async {
    final id = int.tryParse(booking['id'].toString());
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _C.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Hapus dari riwayat?', style: _t(18, FontWeight.w800)),
        content: Text(
          'Hapus pesanan ini dari riwayat? Data asli tetap tersimpan di sistem dan hanya disembunyikan dari tampilanmu.',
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
            child: Text('Ya, Hapus', style: _t(14, FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // Hapus dari tampilan (state lokal)
    setState(() => _hiddenIds.add(id));

    // Simpan lokal agar tidak muncul lagi saat refresh / buka ulang halaman
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _hiddenKey,
      _hiddenIds.map((e) => e.toString()).toList(),
    );

    _showSnack('Pesanan dihapus dari riwayat.');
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

          // Sembunyikan booking yang sudah dihapus dari riwayat (lokal)
          final bookings = snapshot.data!.where((b) {
            final id = int.tryParse(b['id'].toString());
            return id == null || !_hiddenIds.contains(id);
          }).toList();
          if (bookings.isEmpty) {
            return _buildEmptyState();
          }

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
    final statusRaw = booking['status'].toString();
    final isRemovable = statusRaw == 'completed' || statusRaw == 'cancelled';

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

          // Metode pembayaran + tombol hapus dari riwayat (completed / cancelled)
          Row(
            children: [
              Flexible(
                child: Container(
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
              ),
              if (isRemovable) ...[
                const Spacer(),
                _buildRemoveButton(booking),
              ],
            ],
          ),
          // Tombol batalkan: hanya untuk status pending
          if (booking['status'].toString() == 'pending') ...[
            const SizedBox(height: 16),
            _buildCancelButton(booking),
          ],
        ],
      ),
    );
  }

  Widget _buildRemoveButton(dynamic booking) {
    return Material(
      color: _C.roseSoft,
      shape: const StadiumBorder(side: BorderSide(color: _C.roseBorder)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        splashColor: _C.rose.withValues(alpha: 0.12),
        highlightColor: _C.rose.withValues(alpha: 0.06),
        onTap: () => _removeFromHistory(booking),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.delete_outline_rounded, size: 16, color: _C.rose),
              const SizedBox(width: 6),
              Text('Hapus', style: _t(12, FontWeight.w700, color: _C.rose)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCancelButton(dynamic booking) {
    final id = int.tryParse(booking['id'].toString());
    final isThisLoading = _cancellingId != null && _cancellingId == id;
    final isDisabled = _cancellingId != null;

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: Material(
        color: _C.roseSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _C.roseBorder),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          splashColor: _C.rose.withValues(alpha: 0.12),
          highlightColor: _C.rose.withValues(alpha: 0.06),
          onTap: isDisabled ? null : () => _cancelBooking(booking),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isThisLoading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(color: _C.rose, strokeWidth: 2.2),
                )
              else ...[
                Icon(Icons.cancel_outlined,
                    size: 18, color: isDisabled ? _C.muted : _C.rose),
                const SizedBox(width: 8),
                Text(
                  'Batalkan Pesanan',
                  style: _t(13, FontWeight.w800, color: isDisabled ? _C.muted : _C.rose),
                ),
              ],
            ],
          ),
        ),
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