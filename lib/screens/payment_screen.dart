import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import '../api_service.dart';
import '../widgets/glass_container.dart';
import 'package:intl/intl.dart';
import 'payment_detail_screen.dart';
import 'payment_slip_screen.dart';

class PaymentScreen extends StatefulWidget {
  @override
  _PaymentScreenState createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _isLoading = false;
  Map<String, dynamic>? _paymentData;

  @override
  void initState() {
    super.initState();
    _fetchPaymentData();
  }

  Future<void> _fetchPaymentData() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.getSalarySummary();
      if (res['status'] == 200) {
        setState(() {
          _paymentData = res['data'];
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil data gaji: ${res['message']}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _viewSlipGaji() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.getSlipGaji();
      if (res['status'] == 200) {
        final bytes = base64Decode(res['data']['base64']);
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/slip_gaji_${DateTime.now().millisecondsSinceEpoch}.pdf');
        await file.writeAsBytes(bytes);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Scaffold(
              appBar: AppBar(title: Text(res['data']['filename']), backgroundColor: Color(0xFF1a1f36)),
              body: PDFView(filePath: file.path),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Slip gaji tidak tersedia'), backgroundColor: Colors.orange),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat slip: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _requestWithdraw() async {
    // Navigate to native payment slip confirmation screen
    if (_paymentData != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentSlipScreen(paymentData: _paymentData!),
        ),
      );
    }
  }

  String _formatCurrency(dynamic amount) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'IDR ',
      decimalDigits: 0,
    );
    num value = 0;
    if (amount is num) {
      value = amount;
    } else if (amount is String) {
      value = num.tryParse(amount) ?? 0;
    }
    return formatter.format(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: _isLoading && _paymentData == null
              ? Center(child: CircularProgressIndicator(color: Colors.white))
              : RefreshIndicator(
                  onRefresh: _fetchPaymentData,
                  color: Colors.blueAccent,
                child: SingleChildScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                icon: Icon(Icons.arrow_back, color: Colors.white),
                                onPressed: () => Navigator.pop(context),
                              ),
                              Text(
                                'Payment',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            _paymentData?['date'] ?? '-',
                            style: TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),

                      // Main Content Card
                      GlassContainer(
                        width: double.infinity,
                        padding: EdgeInsets.all(24),
                        borderRadius: 30,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildInfoRow('Total Gaji', _formatCurrency(_paymentData?['total_gaji']), Colors.blueAccent),
                            _buildInfoRow('Total Cashbon', _formatCurrency(_paymentData?['total_cashbon']), Colors.redAccent),
                            _buildInfoRow('Total Bonus', _formatCurrency(_paymentData?['total_bonus']), Colors.greenAccent),
                            _buildInfoRow('Potongan Izin/Sakit', '- ${_formatCurrency(_paymentData?['total_potongan'])}', Colors.redAccent),
                            
                            SizedBox(height: 32),
                            
                            // Gaji Bersih Box
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'GAJI BERSIH',
                                    style: TextStyle(
                                      color: Colors.white60,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    _formatCurrency(_paymentData?['gaji_bersih']),
                                    style: TextStyle(
                                      color: Colors.greenAccent,
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            
                            SizedBox(height: 32),
                            
                            _buildDetailRow('Nama', _paymentData?['user']?['username'] ?? '-'),
                            _buildDetailRow('Nomor Rekening', '${_paymentData?['user']?['nomor_rekening'] ?? '-'} (${_paymentData?['user']?['bank_tujuan'] ?? 'N/A'})'),
                            _buildDetailRow('Estimasi Cair', _paymentData?['estimasi_cair'] ?? '-', valueColor: Colors.lightBlueAccent),
                            
                            SizedBox(height: 32),
                            
                            // Action Buttons
                            Row(
                              children: [
                                _buildActionButton(Icons.visibility_outlined, 'SLIP GAJI', onTap: _viewSlipGaji),
                                SizedBox(width: 8),
                                _buildActionButton(Icons.description_outlined, 'RINCIAN', onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PaymentDetailScreen(
                                        initialCashbon: _paymentData?['cashbon'] ?? [],
                                        initialBonus: _paymentData?['bonus'] ?? [],
                                        initialUser: _paymentData?['user'] ?? {},
                                      ),
                                    ),
                                  );
                                }),
                                SizedBox(width: 8),
                                                                _buildActionButton(
                                  (_paymentData?['can_withdraw'] ?? false) ? Icons.wallet_outlined : Icons.lock_outline, 
                                  'CAIRKAN SEKARANG', 
                                  isPrimary: true, 
                                  isEnabled: (_paymentData?['can_withdraw'] ?? false),
                                  onTap: _requestWithdraw
                                ),

                              ],
                            ),
                          ],
                        ),
                      ),
                      
                      SizedBox(height: 24),

                      // Attendance History Section
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'HISTORI KEHADIRAN',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      
                      _paymentData?['kehadiran'] != null && (_paymentData?['kehadiran'] as List).isNotEmpty
                          ? GlassContainer(
                              padding: EdgeInsets.all(20),
                              borderRadius: 24,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(child: Text('TANGGAL', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold))),
                                      Text('STATUS', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  Divider(color: Colors.white12, height: 24),
                                  Column(
                                    children: (_paymentData?['kehadiran'] as List).map<Widget>((item) {
                                      final status = item['status']?.toString().toLowerCase();
                                      Color statusColor = Colors.greenAccent;
                                      if (status == 'sakit') statusColor = Colors.orangeAccent;
                                      if (status == 'alfa' || status == 'izin') statusColor = Colors.redAccent;

                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(item['tanggal'] ?? '-', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                                                  if (item['jam_masuk'] != null)
                                                    Text('${item['jam_masuk']} - ${item['jam_pulang'] ?? ''}', style: TextStyle(color: Colors.white38, fontSize: 10)),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: statusColor.withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: statusColor.withOpacity(0.3)),
                                              ),
                                              child: Text(
                                                item['status']?.toUpperCase() ?? '-',
                                                style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            )
                          : GlassContainer(
                              padding: EdgeInsets.all(40),
                              width: double.infinity,
                              child: Center(
                                child: Column(
                                  children: [
                                    Icon(Icons.event_busy, color: Colors.white12, size: 48),
                                    SizedBox(height: 16),
                                    Text('Belum ada riwayat kehadiran', style: TextStyle(color: Colors.white38)),
                                  ],
                                ),
                              ),
                            ),
                      SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.white70, fontSize: 14)),
          Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color valueColor = Colors.white}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.white38, fontSize: 13)),
          Text(value, style: TextStyle(color: valueColor, fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, {bool isPrimary = false, bool isEnabled = true, required VoidCallback onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: isEnabled ? onTap : () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Hanya bisa dicairkan pada tanggal pencairan dan slip gaji sudah diverifikasi Admin.'),
              backgroundColor: Colors.orange,
            ),
          );
        },
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: isEnabled 
                ? (isPrimary ? Colors.white12 : Colors.white.withOpacity(0.05))
                : Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isEnabled ? Colors.white10 : Colors.white.withOpacity(0.05)),
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: isEnabled ? Colors.white70 : Colors.white24, size: 16),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label, 
                    style: TextStyle(
                      color: isEnabled ? Colors.white70 : Colors.white24, 
                      fontSize: 9, 
                      fontWeight: FontWeight.bold
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
