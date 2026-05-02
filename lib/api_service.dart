import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  // Production domain: workflow.daftartugasku.my.id
  static const String baseUrl = 'http://192.168.5.206:8080/api-android';
  static const _secureStorage = FlutterSecureStorage();

  static Future<Map<String, String>> getHeaders() async {
    // SECURITY: Use secure storage instead of SharedPreferences
    final userId = await _secureStorage.read(key: 'user_id') ?? '';
    final token = await _secureStorage.read(key: 'auth_token') ?? '';
    
    return {
      'Content-Type': 'application/json', 
      'X-User-Id': userId,
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    try {
      // INPUT VALIDATION
      if (username.isEmpty) {
        return {'status': 400, 'message': 'Username tidak boleh kosong'};
      }
      if (password.isEmpty) {
        return {'status': 400, 'message': 'Password tidak boleh kosong'};
      }
      if (username.length < 3) {
        return {'status': 400, 'message': 'Username minimal 3 karakter'};
      }
      if (password.length < 6) {
        return {'status': 400, 'message': 'Password minimal 6 karakter'};
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'username': username, 'password': password}),
          )
          .timeout(Duration(seconds: 15));

      return jsonDecode(response.body);
    } on TimeoutException {
      return {
        'status': 500,
        'message': 'Request timeout - server tidak merespons',
      };
    } on SocketException {
      return {'status': 500, 'message': 'Tidak dapat terhubung ke server'};
    } catch (e) {
      return {'status': 500, 'message': 'Terjadi kesalahan'};
    }
  }

  static Future<Map<String, dynamic>> getDashboardSummary() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/dashboard/summary'), headers: headers)
          .timeout(Duration(seconds: 15));
      return jsonDecode(response.body);
    } on TimeoutException {
      return {'status': 500, 'message': 'Request timeout'};
    } on SocketException {
      return {'status': 500, 'message': 'Connection error'};
    } catch (e) {
      return {'status': 500, 'message': 'Terjadi kesalahan'};
    }
  }

  static Future<Map<String, dynamic>> getAnnouncements() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/announcement/list'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> addAnnouncement(
    Map<String, dynamic> data,
  ) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/announcement/store'),
            headers: headers,
            body: jsonEncode(data),
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> approveAnnouncement(int id) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/announcement/approve/$id'),
            headers: headers,
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> rejectAnnouncement(int id) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(Uri.parse('$baseUrl/announcement/reject/$id'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteAnnouncement(int id) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .delete(
            Uri.parse('$baseUrl/announcement/delete/$id'),
            headers: headers,
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getRoles() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/roles/list'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateRole(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/roles/update/$id'),
            headers: headers,
            body: jsonEncode(data),
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> addRole(Map<String, dynamic> data) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/roles/store'),
            headers: headers,
            body: jsonEncode(data),
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteRole(int id) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .delete(Uri.parse('$baseUrl/roles/delete/$id'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> toggleAnnouncementPermission(
    int userId,
  ) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/announcement/togglePermission/$userId'),
            headers: headers,
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getTasks() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/task/list'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getPaymentByTask(String taskId) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/payment/detail/$taskId'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteTask(String id) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .delete(Uri.parse('$baseUrl/task/delete/$id'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> saveTask({
    String? id,
    required String taskName,
    required String consumer,
    required String status,
    required String dateEntry,
    required String note,
    String? imagePath,
  }) async {
    try {
      final url = id == null
          ? '$baseUrl/task/store'
          : '$baseUrl/task/update/$id';
      final headers = await getHeaders();
      var request = http.MultipartRequest('POST', Uri.parse(url));
      request.headers.addAll(headers);
      request.fields['task_name'] = taskName;
      request.fields['consumer'] = consumer;
      request.fields['status'] = status;
      request.fields['date_entry'] = dateEntry;
      request.fields['note'] = note;

      if (imagePath != null) {
        request.files.add(
          await http.MultipartFile.fromPath('image', imagePath),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Upload error: $e'};
    }
  }

  static Future<Map<String, dynamic>> savePayment({
    required String taskId,
    required String amount,
    required String paymentMethod,
    required String status,
    required String paymentDate,
  }) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/payment/store'),
            headers: headers,
            body: jsonEncode({
              'task_id': taskId,
              'amount': amount,
              'payment_method': paymentMethod,
              'status': status,
              'payment_date': paymentDate,
            }),
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getAbsensiHistory() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/absensi/history'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> submitAbsensi(String status) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/absensi/submit'),
            headers: headers,
            body: jsonEncode({'status': status}),
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> resetPassword(String password) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/profile/reset-password'),
            headers: headers,
            body: jsonEncode({'password': password}),
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    String? imagePath,
    Map<String, String>? data,
  }) async {
    try {
      final headers = await getHeaders();
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/auth/profile/update'),
      );
      request.headers.addAll(headers);
      if (data != null) request.fields.addAll(data);
      if (imagePath != null) {
        request.files.add(
          await http.MultipartFile.fromPath('profile', imagePath),
        );
      }
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Update error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getSalarySummary() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/payment/history'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getSlipGaji() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/payment/slip'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> sendSlip(String base64Pdf) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/payment/send-slip'),
            headers: headers,
            body: jsonEncode({'pdfData': base64Pdf}),
          )
          .timeout(Duration(seconds: 20));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getDailyReport({
    required String date,
  }) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/report/daily?date=$date'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateModalAwal(
    dynamic amount,
    String date,
  ) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/report/modal-awal'),
            headers: headers,
            body: jsonEncode({'amount': amount.toString(), 'date': date}),
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> addTransaction({
    required String tipe,
    required String nama,
    required dynamic harga,
    required String tanggal,
    String? targetUserId,
  }) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/report/transaction/add'),
            headers: headers,
            body: jsonEncode({
              'type': tipe,
              'nama': nama,
              'harga': harga.toString(),
              'tanggal': tanggal,
              'target_user_id': targetUserId,
            }),
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteReportTransaction(
    dynamic id,
  ) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .delete(
            Uri.parse('$baseUrl/report/transaction/delete/$id'),
            headers: headers,
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static String getReportExportUrl(String date, String userId) {
    return '$baseUrl/report/export?date=$date&user_id=$userId';
  }

  // --- PAYMENT MANAGEMENT (Admin Only) ---
  static Future<Map<String, dynamic>> getPaymentManagementList() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/payment-management/list'), headers: headers)
          .timeout(Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> moveSlipToAcc(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/payment-management/move-to-acc'),
            headers: headers,
            body: jsonEncode({'user_id': userId}),
          )
          .timeout(Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> moveSlipFromAcc(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/payment-management/move-from-acc'),
            headers: headers,
            body: jsonEncode({'user_id': userId}),
          )
          .timeout(Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> flushSlipData(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/payment-management/flush'),
            headers: headers,
            body: jsonEncode({'user_id': userId}),
          )
          .timeout(Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> bypassWithdrawal(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/payment-management/bypass'),
            headers: headers,
            body: jsonEncode({'user_id': userId}),
          )
          .timeout(Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> resetBypass(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/payment-management/reset-bypass'),
            headers: headers,
            body: jsonEncode({'user_id': userId}),
          )
          .timeout(Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getSlipPreview(
    String userId,
    String filename,
  ) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/payment-management/slip-preview'),
            headers: headers,
            body: jsonEncode({'user_id': userId, 'filename': filename}),
          )
          .timeout(Duration(seconds: 30));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  // --- IoT INTEGRATION ---
  static Future<Map<String, dynamic>> getIotSummary() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/integration/summary'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getIotDevices() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/integration/devices'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> addIotDevice(
    Map<String, dynamic> data,
  ) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/integration/add-device'),
            headers: headers,
            body: jsonEncode(data),
          )
          .timeout(Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> removeIotDevice(String deviceId) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(
            Uri.parse('$baseUrl/integration/remove-device'),
            headers: headers,
            body: jsonEncode({'device_id': deviceId}),
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> refreshIotDevices() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .post(Uri.parse('$baseUrl/integration/refresh'), headers: headers)
          .timeout(Duration(seconds: 30));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getIotActivities() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/integration/activities'), headers: headers)
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  // --- BANK FILE ---
  static Future<Map<String, dynamic>> getBankFiles() async {
    try {
      final headers = await getHeaders();
      final response = await http
          .get(Uri.parse('$baseUrl/bank-file/list'), headers: headers)
          .timeout(Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> uploadBankFile(
    File file, {
    Function(double)? onProgress,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/bank-file/upload');
      final headers = await getHeaders();

      final request = _MultipartRequestWithProgress(
        'POST',
        url,
        onProgress: (bytes, total) {
          if (onProgress != null && total != null && total > 0) {
            onProgress(bytes / total);
          }
        },
      );

      request.headers.addAll(headers);
      request.files.add(await http.MultipartFile.fromPath('file', file.path));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Upload error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteBankFile(String filename) async {
    try {
      final headers = await getHeaders();
      final response = await http
          .delete(
            Uri.parse('$baseUrl/bank-file/delete/$filename'),
            headers: headers,
          )
          .timeout(Duration(seconds: 10));
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 500, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, String>> getHeadersForDownload() async {
    return await getHeaders();
  }
}

class _MultipartRequestWithProgress extends http.MultipartRequest {
  final Function(int bytes, int? total) onProgress;

  _MultipartRequestWithProgress(
    String method,
    Uri url, {
    required this.onProgress,
  }) : super(method, url);

  @override
  http.ByteStream finalize() {
    final byteStream = super.finalize();
    final total = contentLength;
    int bytes = 0;

    final transformer = StreamTransformer.fromHandlers(
      handleData: (List<int> data, EventSink<List<int>> sink) {
        bytes += data.length;
        onProgress(bytes, total);
        sink.add(data);
      },
    );

    return http.ByteStream(byteStream.transform(transformer));
  }
}
