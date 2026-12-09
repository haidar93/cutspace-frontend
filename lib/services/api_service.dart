import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:3000/api'; 

  // Helper untuk membaca JSON dengan format apapun (Array atau Object)
  static List<dynamic> _parseListResponse(String responseBody) {
    final decoded = jsonDecode(responseBody);

    // Format 1: Array langsung [...]
    if (decoded is List) {
      return decoded;
    }

    // Format 2: Object {"data": [...]}
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is List) return data;
      
      // Format 3: Object {"services": [...]} atau {"barbers": [...]}
      if (decoded['services'] is List) return decoded['services'];
      if (decoded['barbers'] is List) return decoded['barbers'];
    }

    return [];
  }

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

  // UPDATE: getServices dengan parser JSON yang lebih pintar
  static Future<List<dynamic>> getServices() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/services?active=true'),
        headers: {'Accept': 'application/json'},
      );

      print('SERVICES STATUS: ${response.statusCode}');
      print('SERVICES BODY: ${response.body}');

      if (response.statusCode == 200) {
        return _parseListResponse(response.body);
      }
      return [];
    } catch (e) {
      print('GET SERVICES ERROR: $e');
      return [];
    }
  }

  // UPDATE: getBarbers dengan parser JSON yang lebih pintar
  static Future<List<dynamic>> getBarbers() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/barbers'),
        headers: {'Accept': 'application/json'},
      );

      print('BARBERS STATUS: ${response.statusCode}');
      print('BARBERS BODY: ${response.body}');

      if (response.statusCode == 200) {
        return _parseListResponse(response.body);
      }
      return [];
    } catch (e) {
      print('GET BARBERS ERROR: $e');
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
        return _parseListResponse(response.body);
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
        return _parseListResponse(response.body);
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
        return _parseListResponse(response.body);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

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

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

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

  static Future<Map<String, dynamic>> uploadAvatar({
    required String token,
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    try {
      var request = http.MultipartRequest(
        'PUT',
        Uri.parse('$baseUrl/auth/avatar'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      
      request.files.add(
        http.MultipartFile.fromBytes(
          'avatar',
          imageBytes,
          filename: fileName,
          contentType: MediaType('image', 'jpeg'),
        ),
      );

      var response = await request.send();
      var responseData = await response.stream.bytesToString();
      print("RESPONSE UPLOAD: $responseData");
      return jsonDecode(responseData);
    } catch (e) {
      print("ERROR UPLOAD: $e");
      return {'message': 'Terjadi kesalahan upload: $e'};
    }
  }

  static Future<Map<String, dynamic>> cancelBooking({
    required String token,
    required int bookingId,
  }) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/bookings/$bookingId/cancel'),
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
}