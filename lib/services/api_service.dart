import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:3000/api'; 

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'phone': phone,
        }),
      );

      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

  static Future<List<dynamic>> getServices() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/services?active=true'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> getBarbers() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/barbers'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> createBooking({
    required String token,
    required int barberId,
    required int serviceId,
    required String bookingDate,
    required String paymentMethod,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/bookings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token', 
        },
        body: jsonEncode({
          'barberId': barberId,
          'serviceId': serviceId,
          'bookingDate': bookingDate,
          'paymentMethod': paymentMethod,
        }),
      );

      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

  static Future<List<dynamic>> getMyBookings({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/bookings/my-bookings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> getAllBookings({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/bookings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> updateBookingStatus({
    required String token,
    required int bookingId,
    required String status,
  }) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/bookings/$bookingId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': status}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

    // 9. Tambah Layanan (Admin)
  static Future<Map<String, dynamic>> createService({
    required String token,
    required String name,
    required int price,
    required int duration,
    String? description,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/services'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name,
          'price': price,
          'duration': duration,
          'description': description,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

    // 10. Ambil Jadwal Barber
  static Future<List<dynamic>> getMySchedule({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/bookings/my-schedule'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // 11. Update Status Pengerjaan (Barber)
  static Future<Map<String, dynamic>> updateJobStatus({
    required String token,
    required int bookingId,
    required String status,
  }) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/bookings/$bookingId/job-status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': status}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

    // 12. Ambil Profil (Me)
  static Future<Map<String, dynamic>> getMe({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }

  // 13. Logout (Hapus Token Lokal)
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

    // 14. Update Profil (Nama & No HP)
  static Future<Map<String, dynamic>> updateProfile({
    required String token,
    required String name,
    required String phone,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/auth/me'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'name': name, 'phone': phone}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'message': 'Terjadi kesalahan koneksi: $e'};
    }
  }
}