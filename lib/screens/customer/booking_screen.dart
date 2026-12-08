import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

    // 4. Transfer: tampilkan instruksi pembayaran dulu.
    //    Cash: langsung proses booking.
    if (_paymentMethod == 'transfer') {
      final paid = await _showPaymentSheet();
      if (paid != true || !mounted) return; // dibatalkan
    }

    await _processBooking(barberId: barberId, date: date, time: time);
  }

  Future<bool?> _showPaymentSheet() {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      builder: (sheetContext) => _PaymentSheet(
        amountText: 'Rp ${_formatPrice(widget.service['price'])}',
      ),
    );
  }

  // Logika pembuatan booking (API tidak diubah)
  Future<void> _processBooking({
    required int barberId,
    required DateTime date,
    required TimeOfDay time,
  }) async {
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
          // Kembali ke Home (halaman pertama)
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      } else {
        // Tampilkan error detail dari backend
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

/// ─────────────────────────────────────────────
///  Bottom Sheet · Instruksi Pembayaran (simulasi)
/// ─────────────────────────────────────────────
class _PaymentSheet extends StatefulWidget {
  final String amountText;

  const _PaymentSheet({required this.amountText});

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  static const String _accountNumber = '123-456-789';
  static const String _accountName = 'CUTSPACE';

  bool _showQris = false;
  bool _copied = false;

  Future<void> _copyAccount() async {
    await Clipboard.setData(ClipboardData(text: _accountNumber.replaceAll('-', '')));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _C.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: _C.beige,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 20),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTitle(),
                      const SizedBox(height: 20),
                      _buildAmountCard(),
                      const SizedBox(height: 20),
                      _buildMethodToggle(),
                      const SizedBox(height: 14),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: _showQris
                            ? KeyedSubtree(key: const ValueKey('qris'), child: _buildQrisPanel())
                            : KeyedSubtree(key: const ValueKey('bank'), child: _buildBankPanel()),
                      ),
                      const SizedBox(height: 14),
                      _buildNote(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildConfirmButton(),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Batal', style: _t(14, FontWeight.w700, color: _C.mocha)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: _C.ink,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.account_balance_wallet_outlined, color: _C.cream, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Instruksi Pembayaran',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(20, FontWeight.w800, letterSpacing: -0.4),
              ),
              const SizedBox(height: 2),
              Text(
                'Selesaikan pembayaran, lalu konfirmasi.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _t(12, FontWeight.w400, color: _C.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAmountCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2B22), _C.ink],
        ),
        boxShadow: _darkShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Pembayaran',
            style: _t(13, FontWeight.w500, color: const Color(0xCCFFFCF7)),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              widget.amountText,
              style: _t(34, FontWeight.w800, color: _C.paper, letterSpacing: -1, height: 1.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMethodToggle() {
    Widget option(String label, IconData icon, bool selected, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? _C.ink : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: selected ? _C.cream : _C.mocha),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(13, FontWeight.w700, color: selected ? _C.paper : _C.mocha),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.beige),
      ),
      child: Row(
        children: [
          option('Transfer BCA', Icons.account_balance_outlined, !_showQris,
              () => setState(() => _showQris = false)),
          option('QRIS', Icons.qr_code_2_rounded, _showQris,
              () => setState(() => _showQris = true)),
        ],
      ),
    );
  }

  Widget _buildBankPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.beige),
        boxShadow: _softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: _C.cream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _C.beige),
            ),
            alignment: Alignment.center,
            child: Text('BCA', style: _t(14, FontWeight.w800, color: _C.mocha, letterSpacing: 0.5)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nomor Rekening', style: _t(11, FontWeight.w500, color: _C.muted)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _accountNumber,
                    style: _t(20, FontWeight.w800, letterSpacing: 1),
                  ),
                ),
                const SizedBox(height: 2),
                Text('a.n $_accountName', style: _t(12, FontWeight.w600, color: _C.mocha)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: _copied ? _C.ink : _C.cream,
            borderRadius: BorderRadius.circular(30),
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: _copyAccount,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _copied ? Icons.check_rounded : Icons.copy_rounded,
                      size: 15,
                      color: _copied ? _C.cream : _C.mocha,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _copied ? 'Tersalin' : 'Salin',
                      style: _t(12, FontWeight.w700, color: _copied ? _C.cream : _C.mocha),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrisPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _C.beige),
        boxShadow: _softShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _C.beige, width: 1.5),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.qr_code_2_rounded, size: 158, color: _C.ink),
          ),
          const SizedBox(height: 14),
          Text(
            'Scan dengan e-wallet atau m-banking',
            textAlign: TextAlign.center,
            style: _t(12, FontWeight.w600, color: _C.mocha),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _C.cream,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text('QRIS contoh (placeholder)', style: _t(10, FontWeight.w700, color: _C.muted)),
          ),
        ],
      ),
    );
  }

  Widget _buildNote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.beige.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 16, color: _C.mocha),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ini simulasi pembayaran. Tidak ada dana yang benar-benar ditransfer. '
              'Setelah menekan tombol di bawah, booking akan dikirim dan menunggu konfirmasi Admin.',
              style: _t(11, FontWeight.w500, color: _C.mocha, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmButton() {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x66241A14), blurRadius: 26, offset: Offset(0, 12)),
        ],
      ),
      child: ElevatedButton(
        onPressed: () => Navigator.pop(context, true),
        style: ElevatedButton.styleFrom(
          backgroundColor: _C.ink,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline_rounded, size: 20),
            const SizedBox(width: 10),
            Text('Saya Sudah Bayar', style: _t(16, FontWeight.w700, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}