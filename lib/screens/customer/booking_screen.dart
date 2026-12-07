import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';

/// ─────────────────────────────────────────────
///  CUTSPACE · Booking Screen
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

const List<BoxShadow> _darkShadow = [
  BoxShadow(color: Color(0x40241A14), blurRadius: 24, offset: Offset(0, 10)),
];

class BookingScreen extends StatefulWidget {
  final Map<String, dynamic> service;

  const BookingScreen({super.key, required this.service});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  int? _selectedBarberId;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _paymentMethod = 'cash';
  bool _isLoading = false;

  late Future<List<dynamic>> _barbersFuture;

  @override
  void initState() {
    super.initState();
    _barbersFuture = ApiService.getBarbers();
  }

  // ───────────── Logic ─────────────

  /// Ambil ID barber dari data API secara aman.
  /// Mengembalikan null kalau tidak ada ID yang valid (tidak pernah memaksa angka).
  int? _barberUserId(dynamic barber) {
    if (barber is! Map) return null;
    final user = barber['user'];
    final raw = barber['userId'] ??
        barber['user_id'] ??
        (user is Map ? user['id'] : null) ??
        barber['id'];
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickTime() async {
    FocusScope.of(context).unfocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _submitBooking() async {
    if (_isLoading) return;

    // 1. Lepas fokus, lalu tunggu frame selesai supaya semua setState
    //    dari tap/picker sudah ter-render sebelum state dibaca.
    FocusScope.of(context).unfocus();
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    // 2. Salin state ke variabel lokal (snapshot) sekali saja.
    final int? barberId = _selectedBarberId;
    final DateTime? date = _selectedDate;
    final TimeOfDay? time = _selectedTime;

    // 3. Validasi ketat: TIDAK ada fallback yang memaksa nilai.
    if (barberId == null) {
      _showError('Silakan pilih Barber terlebih dahulu!');
      return;
    }
    if (date == null) {
      _showError('Silakan pilih Tanggal terlebih dahulu!');
      return;
    }
    if (time == null) {
      _showError('Silakan pilih Jam terlebih dahulu!');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final dateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null || token.isEmpty) {
        _showError('Sesi login berakhir. Silakan login ulang.');
        return;
      }

      final response = await ApiService.createBooking(
        token: token,
        barberId: barberId,
        serviceId: widget.service['id'],
        bookingDate: dateTime.toUtc().toIso8601String(),
        paymentMethod: _paymentMethod,
      );

      if (response['message'] == 'Booking berhasil dibuat, menunggu konfirmasi Admin') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Booking Berhasil! Menunggu konfirmasi Admin.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
            } else {
        // TAMPILKAN ERROR DETAIL DARI BACKEND
        _showError('${response['message'] ?? 'Booking gagal'}\nDetail: $response');
      }
    } catch (e) {
      _showError('Error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ───────────── Helpers ─────────────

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
        title: Text('Detail Booking', style: _t(18, FontWeight.w800, letterSpacing: -0.2)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildServiceCard(),
            const SizedBox(height: 32),
            _buildLabel('Pilih Barber'),
            const SizedBox(height: 14),
            _buildBarbers(),
            const SizedBox(height: 28),
            _buildLabel('Jadwal Kedatangan'),
            const SizedBox(height: 14),
            _buildSchedule(),
            const SizedBox(height: 28),
            _buildLabel('Metode Pembayaran'),
            const SizedBox(height: 14),
            _buildPayment(),
          ],
        ),
      ),
      bottomNavigationBar: _buildSubmitBar(),
    );
  }

  Widget _buildLabel(String text) {
    return Text(text, style: _t(17, FontWeight.w800, letterSpacing: -0.3));
  }

  // ── Info layanan ──
  Widget _buildServiceCard() {
    final s = widget.service;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _C.beige, width: 1),
        boxShadow: _softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _C.ink,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.content_cut, color: _C.cream, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  (s['name'] ?? 'Service').toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _t(22, FontWeight.w800, height: 1.2, letterSpacing: -0.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            (s['description'] ?? 'Tidak ada deskripsi').toString(),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: _t(13, FontWeight.w400, color: _C.muted, height: 1.5),
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: _C.beige),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rp ${_formatPrice(s['price'])}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(20, FontWeight.w800, color: _C.mocha),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _C.cream,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.schedule_rounded, size: 15, color: _C.mocha),
                    const SizedBox(width: 6),
                    Text(
                      '${s['duration']} Menit',
                      style: _t(12, FontWeight.w700, color: _C.mocha),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Pilih barber ──
  Widget _buildBarbers() {
    return FutureBuilder<List<dynamic>>(
      future: _barbersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 132,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              clipBehavior: Clip.none,
              itemCount: 4,
              itemBuilder: (_, __) => Container(
                width: 100,
                margin: const EdgeInsets.only(right: 14),
                decoration: BoxDecoration(
                  color: _C.beige.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _C.paper,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _C.beige),
            ),
            child: Text(
              'Tidak ada barber tersedia.',
              style: _t(13, FontWeight.w500, color: _C.mocha),
            ),
          );
        }

        final barbers = snapshot.data!;

        return SizedBox(
          height: 136,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            clipBehavior: Clip.none,
            itemCount: barbers.length,
            itemBuilder: (context, index) {
              final barber = barbers[index];
              final int? barberId = _barberUserId(barber);
              final isSelected = barberId != null && _selectedBarberId == barberId;
              final photo = barber['photoUrl'];

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (barberId == null) {
                    _showError('Data barber tidak memiliki ID yang valid.');
                    return;
                  }
                  setState(() {
                    _selectedBarberId = barberId;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  width: 100,
                  margin: const EdgeInsets.only(right: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected ? _C.ink : _C.paper,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isSelected ? _C.ink : _C.beige,
                      width: 1,
                    ),
                    boxShadow: isSelected ? _darkShadow : _softShadow,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? _C.beige : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: (photo != null && photo.toString().isNotEmpty)
                              ? Image.network(
                                  photo.toString(),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _avatarFallback(isSelected),
                                )
                              : _avatarFallback(isSelected),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        (barber['name'] ?? 'Barber').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: _t(
                          12,
                          FontWeight.w700,
                          color: isSelected ? _C.paper : _C.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _avatarFallback(bool isSelected) {
    return Container(
      color: isSelected ? _C.beige : _C.cream,
      alignment: Alignment.center,
      child: Icon(Icons.person_rounded, color: isSelected ? _C.ink : _C.mocha, size: 30),
    );
  }

  // ── Tanggal & jam ──
  Widget _buildSchedule() {
    final dateText = _selectedDate == null
        ? 'Pilih Tanggal'
        : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}';
    final timeText = _selectedTime == null ? 'Pilih Jam' : _selectedTime!.format(context);

    return Row(
      children: [
        Expanded(
          child: _scheduleCard(
            icon: Icons.calendar_month_rounded,
            caption: 'Tanggal',
            value: dateText,
            filled: _selectedDate != null,
            onTap: _pickDate,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _scheduleCard(
            icon: Icons.access_time_rounded,
            caption: 'Jam',
            value: timeText,
            filled: _selectedTime != null,
            onTap: _pickTime,
          ),
        ),
      ],
    );
  }

  Widget _scheduleCard({
    required IconData icon,
    required String caption,
    required String value,
    required bool filled,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _C.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: filled ? _C.ink : _C.beige, width: filled ? 1.4 : 1),
          boxShadow: _softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: filled ? _C.ink : _C.cream,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: filled ? _C.cream : _C.mocha),
            ),
            const SizedBox(height: 14),
            Text(caption, style: _t(11, FontWeight.w500, color: _C.muted)),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _t(14, FontWeight.w700, color: filled ? _C.ink : _C.muted),
            ),
          ],
        ),
      ),
    );
  }

  // ── Pembayaran ──
  Widget _buildPayment() {
    return Row(
      children: [
        Expanded(
          child: _paymentCard(
            value: 'cash',
            title: 'Cash',
            subtitle: 'Bayar di tempat',
            icon: Icons.payments_outlined,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _paymentCard(
            value: 'transfer',
            title: 'Transfer',
            subtitle: 'Via bank',
            icon: Icons.account_balance_outlined,
          ),
        ),
      ],
    );
  }

  Widget _paymentCard({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = _paymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _paymentMethod = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? _C.ink : _C.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? _C.ink : _C.beige, width: 1),
          boxShadow: selected ? _darkShadow : _softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 24, color: selected ? _C.beige : _C.mocha),
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  size: 20,
                  color: selected ? _C.beige : _C.beige,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _t(14, FontWeight.w700, color: selected ? _C.paper : _C.ink),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _t(
                11,
                FontWeight.w400,
                color: selected ? const Color(0xB3FFFCF7) : _C.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Tombol konfirmasi (fixed di bawah) ──
  Widget _buildSubmitBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      decoration: const BoxDecoration(color: _C.cream),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: Container(
          width: double.infinity,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(color: Color(0x66241A14), blurRadius: 28, offset: Offset(0, 14)),
            ],
          ),
          child: ElevatedButton(
            onPressed: _isLoading ? null : _submitBooking,
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.ink,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _C.ink,
              disabledForegroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Konfirmasi Booking',
                        style: _t(16, FontWeight.w700, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.arrow_forward_rounded, size: 20),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}