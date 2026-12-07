import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/api_service.dart';
import 'booking_screen.dart';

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

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  late Future<List<dynamic>> _servicesFuture;

  @override
  void initState() {
    super.initState();
    _servicesFuture = ApiService.getServices();
  }

  Future<void> _refresh() async {
    setState(() {
      _servicesFuture = ApiService.getServices();
    });
    await _servicesFuture;
  }

  String _getServiceImage(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('haircut') || lowerName.contains('potong')) {
      return 'https://images.unsplash.com/photo-1503951914875-452162b0f3f1?q=80&w=500&auto=format&fit=crop';
    } else if (lowerName.contains('wash') || lowerName.contains('cuci')) {
      return 'https://images.unsplash.com/photo-1585747860715-2ba37e788b70?q=80&w=500&auto=format&fit=crop';
    } else if (lowerName.contains('coloring') || lowerName.contains('cat')) {
      return 'https://images.unsplash.com/photo-1560066984-138dadb4c035?q=80&w=500&auto=format&fit=crop';
    } else if (lowerName.contains('shaving') ||
        lowerName.contains('kumis') ||
        lowerName.contains('jenggot')) {
      return 'https://images.unsplash.com/photo-1621605815971-fbc98d665033?q=80&w=500&auto=format&fit=crop';
    }
    return 'https://images.unsplash.com/photo-1622286342621-4bd786c2447c?q=80&w=500&auto=format&fit=crop';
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
        title: Text('Our Services', style: _t(18, FontWeight.w800, letterSpacing: -0.2)),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _servicesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _C.ink, strokeWidth: 2.5),
            );
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final services = snapshot.data!;

          return RefreshIndicator(
            color: _C.ink,
            backgroundColor: _C.paper,
            onRefresh: _refresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              itemCount: services.length,
              itemBuilder: (context, index) => _buildServiceCard(services[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _buildServiceCard(dynamic service) {
    final name = (service['name'] ?? 'Service').toString();
    final description = (service['description'] ?? '').toString();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => BookingScreen(service: service)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _C.paper,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _C.beige, width: 1),
          boxShadow: _softShadow,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                width: 92,
                height: 92,
                child: Image.network(
                  _getServiceImage(name),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: _C.beige,
                    alignment: Alignment.center,
                    child: const Icon(Icons.content_cut, color: _C.mocha, size: 28),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(15, FontWeight.w800, letterSpacing: -0.2),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _t(11, FontWeight.w400, color: _C.muted, height: 1.4),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Rp ${_formatPrice(service['price'])}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(14, FontWeight.w800, color: _C.mocha),
                        ),
                      ),
                      if (service['duration'] != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _C.cream,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            '${service['duration']} mnt',
                            maxLines: 1,
                            style: _t(10, FontWeight.w700, color: _C.mocha),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(color: _C.ink, shape: BoxShape.circle),
              child: const Icon(Icons.arrow_forward_rounded, color: _C.cream, size: 18),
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
      onRefresh: _refresh,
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
              child: const Icon(Icons.content_cut, size: 34, color: _C.mocha),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Gagal memuat layanan.',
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