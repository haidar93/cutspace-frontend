import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Kartu "Total Pendapatan" besar bergaya premium untuk dashboard admin.
///
/// Contoh pemakaian di admin_dashboard_screen.dart:
///   AdminRevenueCard(totalRevenue: stats['totalRevenue'])
class AdminRevenueCard extends StatelessWidget {
  final dynamic totalRevenue;
  final String label;
  final String? caption;

  const AdminRevenueCard({
    super.key,
    required this.totalRevenue,
    this.label = 'Total Pendapatan',
    this.caption,
  });

  static const _ink = Color(0xFF241A14);
  static const _beige = Color(0xFFE9DED0);
  static const _paper = Color(0xFFFFFCF7);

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

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2B22), _ink],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x4D241A14), blurRadius: 36, offset: Offset(0, 18)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            // Lingkaran dekoratif halus
            Positioned(
              right: -40,
              top: -50,
              child: Container(
                width: 170,
                height: 170,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x0FFFFCF7),
                ),
              ),
            ),
            Positioned(
              right: 30,
              bottom: -70,
              child: Container(
                width: 130,
                height: 130,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x0AFFFCF7),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Color(0x26FFFCF7),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.account_balance_wallet_outlined,
                            size: 20, color: _beige),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xCCFFFCF7),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'Rp',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: _beige,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatPrice(totalRevenue),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 44,
                            fontWeight: FontWeight.w800,
                            color: _paper,
                            letterSpacing: -1.2,
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (caption != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      caption!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: const Color(0x99FFFCF7),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}