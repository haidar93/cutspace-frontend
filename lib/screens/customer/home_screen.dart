import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_service.dart';
import 'all_barbers_screen.dart';
import 'booking_screen.dart';
import 'services_screen.dart';
import '../profile_screen.dart';

class _C {
  static const cream = Color(0xFFF7F1E8);
  static const ink = Color(0xFF241A14);
  static const beige = Color(0xFFE9DED0);
  static const paper = Color(0xFFFFFCF7);
  static const mocha = Color(0xFF6D4C41);
  static const muted = Color(0xFF9A8F85);
}

TextStyle _t(double size, FontWeight weight, {Color color = _C.ink, double? height, double? letterSpacing}) {
  return GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  late Future<List<dynamic>> _servicesFuture;
  late Future<List<dynamic>> _barbersFuture;
  String _userName = 'Customer'; 
  String? _avatarUrl; // Variabel untuk menyimpan URL Foto Profil

  @override
  void initState() {
    super.initState();
    _servicesFuture = ApiService.getServices();
    _barbersFuture = ApiService.getBarbers();
    _loadUserData(); // Ambil nama & foto user
  }

  // ── FUNGSI AMBIL NAMA & FOTO USER ──
  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token != null) {
      final res = await ApiService.getMe(token: token);
      if (res['data'] != null) {
        setState(() {
          _userName = res['data']['name'] ?? 'Customer';
          _avatarUrl = res['data']['avatarUrl']; // Ambil link foto dari database
        });
      }
    }
  }

  // ── NAVIGASI ──
  void _openServices() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ServicesScreen()),
    );
  }

  void _openAllBarbers() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AllBarbersScreen()),
    );
  }

  // ── TRIK MAPPING FOTO LAYANAN ──
  String _getServiceImage(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('haircut') || lowerName.contains('potong')) {
      return 'https://images.unsplash.com/photo-1503951914875-452162b0f3f1?q=80&w=500&auto=format&fit=crop';
    } else if (lowerName.contains('wash') || lowerName.contains('cuci')) {
      return 'https://images.unsplash.com/photo-1585747860715-2ba37e788b70?q=80&w=500&auto=format&fit=crop';
    } else if (lowerName.contains('coloring') || lowerName.contains('cat')) {
      return 'https://images.unsplash.com/photo-1560066984-138dadb4c035?q=80&w=500&auto=format&fit=crop';
    } else if (lowerName.contains('shaving') || lowerName.contains('kumis') || lowerName.contains('jenggot')) {
      return 'https://images.unsplash.com/photo-1621605815971-fbc98d665033?q=80&w=500&auto=format&fit=crop';
    }
    return 'https://images.unsplash.com/photo-1622286342621-4bd786c2447c?q=80&w=500&auto=format&fit=crop'; 
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.content_cut, color: _C.ink, size: 28),
                        const SizedBox(width: 8),
                        Text('CUTSPACE', style: _t(20, FontWeight.w800, letterSpacing: 1.5)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Good Morning,\n$_userName!', style: _t(32, FontWeight.w800, height: 1.1)),
                    const SizedBox(height: 8),
                    Text('Ready for a fresh new look?', style: _t(14, FontWeight.w400, color: Colors.grey)),
                  ],
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
                  },
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: _C.beige,
                      shape: BoxShape.circle,
                      border: Border.all(color: _C.ink, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.transparent,
                      // TAMPILKAN FOTO PROFIL DARI CLOUDINARY (JIKA ADA)
                      backgroundImage: (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                          ? NetworkImage(_avatarUrl!)
                          : null,
                      // JIKA BELUM ADA FOTO, TAMPILKAN IKON ORANG
                      child: (_avatarUrl == null || _avatarUrl!.isEmpty)
                          ? const Icon(Icons.person, color: _C.ink, size: 28)
                          : null,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 2. SEARCH BAR
            Container(
              decoration: BoxDecoration(
                color: _C.paper,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: const TextField(
                decoration: InputDecoration(
                  hintText: 'Search services...',
                  hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                  prefixIcon: Icon(Icons.search, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 3. PROMOTIONAL BANNER
            Container(
              width: double.infinity,
              height: 190,
              decoration: BoxDecoration(
                color: _C.ink,
                borderRadius: BorderRadius.circular(24),
                image: const DecorationImage(
                  image: NetworkImage('https://images.unsplash.com/photo-1622286342621-4bd786c2447c?q=80&w=1000&auto=format&fit=crop'),
                  fit: BoxFit.cover,
                  opacity: 0.4,
                ),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Premium\nBarbershop\nExperience', style: _t(22, FontWeight.bold, color: Colors.white, height: 1.1)),
                  const SizedBox(height: 8),
                  Text('Book now and get the best service.', style: _t(12, FontWeight.w400, color: Colors.white70)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _openServices,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _C.beige,
                      foregroundColor: _C.ink,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      minimumSize: const Size(0, 36),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Book Now', style: _t(12, FontWeight.bold)),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward, size: 14),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // 4. OUR SERVICES (DENGAN FOTO)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Our Services', style: _t(20, FontWeight.w800)),
                TextButton(
                  onPressed: _openServices,
                  child: Text('See All', style: _t(14, FontWeight.bold, color: _C.mocha)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            FutureBuilder<List<dynamic>>(
              future: _servicesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                  return Text('Gagal memuat layanan.', style: _t(14, FontWeight.w400, color: Colors.grey));
                }

                return SizedBox(
                  height: 184,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: snapshot.data!.length,
                    itemBuilder: (context, index) {
                      final service = snapshot.data![index];
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => BookingScreen(service: service)),
                          );
                        },
                        child: Container(
                          width: 140,
                          margin: const EdgeInsets.only(right: 16),
                          decoration: BoxDecoration(
                            color: _C.paper,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                child: Image.network(
                                  _getServiceImage((service['name'] ?? '').toString()),
                                  height: 100,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    height: 100,
                                    width: double.infinity,
                                    color: _C.beige,
                                    child: const Icon(Icons.content_cut, size: 36, color: _C.mocha),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      service['name'],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(14, FontWeight.w700),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Rp ${service['price']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(12, FontWeight.w600, color: _C.mocha),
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
              },
            ),

            const SizedBox(height: 32),

            // 5. OUR BARBERS (DENGAN FOTO)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Our Barbers', style: _t(20, FontWeight.w800)),
                TextButton(
                  onPressed: _openAllBarbers,
                  child: Text('See All', style: _t(14, FontWeight.bold, color: _C.mocha)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            FutureBuilder<List<dynamic>>(
              future: _barbersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                  return Text('Gagal memuat barber.', style: _t(14, FontWeight.w400, color: Colors.grey));
                }

                return SizedBox(
                  height: 196,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: snapshot.data!.length,
                    itemBuilder: (context, index) {
                      final barber = snapshot.data![index];
                      final photoUrl = barber['photoUrl'];

                      return Container(
                        width: 150,
                        margin: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(
                          color: _C.paper,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5)),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                              child: (photoUrl != null && photoUrl.toString().isNotEmpty)
                                  ? Image.network(
                                      photoUrl,
                                      height: 120,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Container(
                                        height: 120,
                                        color: _C.beige,
                                        child: const Icon(Icons.person, size: 50, color: _C.ink),
                                      ),
                                    )
                                  : Container(
                                      height: 120,
                                      color: _C.beige,
                                      child: const Icon(Icons.person, size: 50, color: _C.ink),
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    barber['name'] ?? 'Barber',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _t(14, FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.star, color: Colors.amber, size: 16),
                                      const SizedBox(width: 4),
                                      Text('4.9', style: _t(12, FontWeight.bold, color: Colors.grey)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}