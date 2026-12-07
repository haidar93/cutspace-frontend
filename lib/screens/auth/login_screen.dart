import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_service.dart';
import '../admin/admin_home_screen.dart';
import '../barber/barber_home_screen.dart';
import '../customer/customer_main_screen.dart';
import 'register_screen.dart';

/// ─────────────────────────────────────────────
///  CUTSPACE · Login Screen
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

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _rememberMe = false;
  bool _isLoading = false; // Variabel untuk status loading

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ───────────── Login logic (tidak diubah) ─────────────
  Future<void> _handleLogin() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email dan Password wajib diisi!')),
      );
      return;
    }

    setState(() {
      _isLoading = true; // Mulai loading
    });

    try {
      final response = await ApiService.login(
        email: _emailController.text,
        password: _passwordController.text,
      );

      if (response['token'] != null) {
        // Simpan token ke SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', response['token']);
        await prefs.setString('role', response['user']['role']);

        if (mounted) {
          // LOGIKA NAVIGASI BERDASARKAN ROLE
          final role = response['user']['role'];

          Widget destination;
          if (role == 'admin') {
            destination = const AdminHomeScreen();
          } else if (role == 'barber') {
            destination = const BarberHomeScreen();
          } else {
            destination = const CustomerMainScreen();
          }

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => destination),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response['message'] ?? 'Login gagal')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error koneksi: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false; // Selesai loading
        });
      }
    }
  }

  // ───────────── UI ─────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.cream,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome Back!',
                    style: _t(28, FontWeight.w800, letterSpacing: -0.6),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Login to your account to continue',
                    style: _t(14, FontWeight.w400, color: _C.muted),
                  ),
                  const SizedBox(height: 28),
                  _buildTextField(
                    controller: _emailController,
                    label: 'Email Address',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _passwordController,
                    label: 'Password',
                    icon: Icons.lock_outline_rounded,
                    isPassword: true,
                  ),
                  const SizedBox(height: 8),
                  _buildOptionsRow(),
                  const SizedBox(height: 16),
                  _buildLoginButton(),
                  const SizedBox(height: 28),
                  _buildDivider(),
                  const SizedBox(height: 24),
                  _buildSocialButtons(),
                  const SizedBox(height: 32),
                  _buildRegisterLink(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Header: foto barbershop + overlay gelap + panel glassmorphism
  Widget _buildHeader() {
    const imageUrl =
        'https://images.unsplash.com/photo-1503951914875-452162b0f3f1?q=80&w=1000&auto=format&fit=crop';

    return Container(
      height: 320,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: _C.ink,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
        boxShadow: [
          BoxShadow(color: Color(0x33241A14), blurRadius: 30, offset: Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const ColoredBox(color: _C.ink),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _C.ink.withValues(alpha: 0.55),
                    _C.ink.withValues(alpha: 0.85),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
                      decoration: BoxDecoration(
                        color: _C.paper.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: _C.paper.withValues(alpha: 0.28),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: _C.beige,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(Icons.content_cut, color: _C.ink, size: 28),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'CUTSPACE',
                            style: _t(26, FontWeight.w800, color: _C.paper, letterSpacing: 3),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Look Sharp, Feel Better.',
                            style: _t(13, FontWeight.w400, color: const Color(0xCCFFFCF7)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _rememberMe,
                  onChanged: (val) {
                    setState(() {
                      _rememberMe = val!;
                    });
                  },
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  side: const BorderSide(color: _C.mocha, width: 1.4),
                  activeColor: _C.ink,
                  checkColor: _C.cream,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  'Remember me',
                  overflow: TextOverflow.ellipsis,
                  style: _t(13, FontWeight.w500, color: _C.mocha),
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () {},
          style: TextButton.styleFrom(
            foregroundColor: _C.ink,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text('Forgot password?', style: _t(13, FontWeight.w700)),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color(0x33241A14), blurRadius: 24, offset: Offset(0, 10)),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleLogin,
        style: ElevatedButton.styleFrom(
          backgroundColor: _C.ink,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _C.ink,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Text('Login', style: _t(16, FontWeight.w700, color: Colors.white)),
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: _C.beige, thickness: 1.2)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('or continue with', style: _t(12, FontWeight.w500, color: _C.muted)),
        ),
        Expanded(child: Divider(color: _C.beige, thickness: 1.2)),
      ],
    );
  }

  Widget _buildSocialButtons() {
    return Row(
      children: [
        Expanded(
          child: _socialButton(
            icon: Icons.g_mobiledata_rounded,
            iconSize: 30,
            label: 'Google',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _socialButton(
            icon: Icons.apple,
            iconSize: 22,
            label: 'Apple',
          ),
        ),
      ],
    );
  }

  Widget _socialButton({
    required IconData icon,
    required double iconSize,
    required String label,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: _softShadow,
      ),
      child: OutlinedButton(
        onPressed: () {},
        style: OutlinedButton.styleFrom(
          backgroundColor: _C.paper,
          foregroundColor: _C.ink,
          side: const BorderSide(color: _C.beige, width: 1),
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: iconSize, color: _C.ink),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: _t(14, FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text("Don't have an account? ", style: _t(14, FontWeight.w400, color: _C.mocha)),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const RegisterScreen()),
              );
            },
            child: Text('Register', style: _t(14, FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  // Widget Kustom Input Field
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    TextInputType? keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _C.paper,
        borderRadius: BorderRadius.circular(18),
        boxShadow: _softShadow,
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword ? !_isPasswordVisible : false,
        keyboardType: keyboardType,
        cursorColor: _C.ink,
        style: _t(14, FontWeight.w500),
        decoration: InputDecoration(
          hintText: label,
          hintStyle: _t(14, FontWeight.w400, color: _C.muted),
          prefixIcon: Icon(icon, color: _C.mocha, size: 22),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _isPasswordVisible
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: _C.muted,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordVisible = !_isPasswordVisible;
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 18),
        ),
      ),
    );
  }
}