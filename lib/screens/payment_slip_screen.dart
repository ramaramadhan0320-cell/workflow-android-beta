import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../api_service.dart';
import '../widgets/glass_container.dart';

class PaymentSlipScreen extends StatefulWidget {
  final Map<String, dynamic> paymentData;

  const PaymentSlipScreen({Key? key, required this.paymentData}) : super(key: key);

  @override
  _PaymentSlipScreenState createState() => _PaymentSlipScreenState();
}

class _PaymentSlipScreenState extends State<PaymentSlipScreen> {
  bool _isLoading = false;
  bool _isConfirmed = false;
  bool _isSent = false;
  String _sentFilename = '';
  String _sentDate = '';

  @override
  void initState() {
    super.initState();
    // Initialize state from paymentData
    if (widget.paymentData['slip_sent'] == true) {
      _isSent = true;
      _sentFilename = widget.paymentData['slip_filename'] ?? '';
      _sentDate = widget.paymentData['slip_sent_at'] ?? '';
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

  Future<void> _generateAndSendPdf() async {
    setState(() => _isLoading = true);

    try {
      final pdf = pw.Document();
      final data = widget.paymentData;
      final user = data['user'] ?? {};
      final currentDate = DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now());
      final periode = DateFormat('MMMM yyyy').format(DateTime.now());

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text('SLIP GAJI KARYAWAN', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Periode: $periode', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                      pw.Divider(thickness: 2),
                      pw.SizedBox(height: 20),
                    ],
                  ),
                ),
                _buildPdfSectionTitle('Data Karyawan'),
                _buildPdfRow('Nama', user['username'] ?? 'N/A'),
                _buildPdfRow('ID Karyawan', user['id']?.toString() ?? 'N/A'),
                pw.SizedBox(height: 20),
                _buildPdfSectionTitle('Rincian Gaji'),
                _buildPdfRow('Gaji Pokok', _formatCurrency(data['total_gaji'])),
                _buildPdfRow('Bonus', '+ ${_formatCurrency(data['total_bonus'])}'),
                _buildPdfRow('Cashbon', '- ${_formatCurrency(data['total_cashbon'])}'),
                _buildPdfRow('Potongan (Izin/Sakit)', '- ${_formatCurrency(data['total_potongan'])}'),
                pw.SizedBox(height: 10),
                pw.Container(
                  padding: pw.EdgeInsets.all(10),
                  color: PdfColors.grey200,
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('GAJI BERSIH', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text(_formatCurrency(data['gaji_bersih']), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),
                _buildPdfSectionTitle('Informasi Pencairan'),
                _buildPdfRow('Bank Tujuan', user['bank_tujuan'] ?? 'N/A'),
                _buildPdfRow('Nomor Rekening', user['nomor_rekening'] ?? 'N/A'),
                _buildPdfRow('Tanggal Pencairan', data['estimasi_cair'] ?? 'N/A'),
                pw.Spacer(),
                pw.Divider(),
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text('Slip ini dibuat secara otomatis oleh sistem dan berlaku sebagai bukti penggajian.', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.Text('Tanggal Cetak: $currentDate', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );

      final bytes = await pdf.save();
      final base64Pdf = base64Encode(bytes);

      final res = await ApiService.sendSlip(base64Pdf);
      if (res['status'] == 200) {
        setState(() {
          _isSent = true;
          _sentFilename = res['filename'] ?? 'slip.pdf';
          _sentDate = currentDate;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Slip gaji berhasil dikirim ke Admin'), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim: ${res['message']}'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _generateAndDownloadPdf() async {
    setState(() => _isLoading = true);
    try {
      final pdf = pw.Document();
      // ... same generation logic ...
      final data = widget.paymentData;
      final user = data['user'] ?? {};
      final currentDate = DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now());
      final periode = DateFormat('MMMM yyyy').format(DateTime.now());

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text('SLIP GAJI KARYAWAN', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Periode: $periode', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                      pw.Divider(thickness: 2),
                      pw.SizedBox(height: 20),
                    ],
                  ),
                ),
                _buildPdfSectionTitle('Data Karyawan'),
                _buildPdfRow('Nama', user['username'] ?? 'N/A'),
                _buildPdfRow('ID Karyawan', user['id']?.toString() ?? 'N/A'),
                pw.SizedBox(height: 20),
                _buildPdfSectionTitle('Rincian Gaji'),
                _buildPdfRow('Gaji Pokok', _formatCurrency(data['total_gaji'])),
                _buildPdfRow('Bonus', '+ ${_formatCurrency(data['total_bonus'])}'),
                _buildPdfRow('Cashbon', '- ${_formatCurrency(data['total_cashbon'])}'),
                _buildPdfRow('Potongan (Izin/Sakit)', '- ${_formatCurrency(data['total_potongan'])}'),
                pw.SizedBox(height: 10),
                pw.Container(
                  padding: pw.EdgeInsets.all(10),
                  color: PdfColors.grey200,
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('GAJI BERSIH', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.Text(_formatCurrency(data['gaji_bersih']), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),
                _buildPdfSectionTitle('Informasi Pencairan'),
                _buildPdfRow('Bank Tujuan', user['bank_tujuan'] ?? 'N/A'),
                _buildPdfRow('Nomor Rekening', user['nomor_rekening'] ?? 'N/A'),
                _buildPdfRow('Tanggal Pencairan', data['estimasi_cair'] ?? 'N/A'),
                pw.Spacer(),
                pw.Divider(),
                pw.Center(
                  child: pw.Column(
                    children: [
                      pw.Text('Slip ini dibuat secara otomatis oleh sistem dan berlaku sebagai bukti penggajian.', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.Text('Tanggal Cetak: $currentDate', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );

      final bytes = await pdf.save();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/slip_gaji_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(bytes);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Slip berhasil di-generate'), backgroundColor: Colors.blue),
      );

      // Open PDF
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            appBar: AppBar(title: Text('Preview Slip Gaji'), backgroundColor: Color(0xFF1a1f36)),
            body: PDFView(filePath: file.path),
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  pw.Widget _buildPdfSectionTitle(String title) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.Divider(),
        pw.SizedBox(height: 5),
      ],
    );
  }

  pw.Widget _buildPdfRow(String label, String value) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(color: PdfColors.grey700)),
          pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  void _showConfirmationModal() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Text('Konfirmasi Slip Gaji', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      border: Border.all(color: Colors.orange.shade200),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('⚠️ Perhatian:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade900)),
                        SizedBox(height: 4),
                        Text('Segala data pribadi yang sudah anda masukan telah dinyatakan benar. Dengan mencentang opsi ini maka, mekanisme pencairan gaji akan dijalankan.', style: TextStyle(fontSize: 12, color: Colors.black87)),
                        SizedBox(height: 4),
                        Text('Kesalahan pada data ada di luar tanggung jawab kami sebagai admin.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.red.shade600)),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _isConfirmed,
                        activeColor: Colors.green,
                        onChanged: (bool? value) {
                          setStateModal(() {
                            _isConfirmed = value ?? false;
                          });
                        },
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12.0),
                          child: Text('Saya telah mengisi data dengan benar', style: TextStyle(fontSize: 13, color: Colors.black87)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    setStateModal(() => _isConfirmed = false);
                    Navigator.pop(context);
                  },
                  child: Text('Batal', style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isConfirmed ? Colors.green : Colors.grey,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: _isConfirmed ? () {
                    Navigator.pop(context);
                    _generateAndSendPdf();
                  } : null,
                  child: Text('Konfirmasi & Kirim', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.paymentData;
    final user = data['user'] ?? {};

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
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Text('Slip Gaji', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w300)),
                      ],
                    ),
                    Text(DateFormat('dd/MM/yyyy').format(DateTime.now()), style: TextStyle(color: Colors.white60, fontSize: 12)),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: GlassContainer(
                    width: double.infinity,
                    padding: EdgeInsets.all(0),
                    borderRadius: 24,
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.all(24),
                            child: Container(
                              padding: EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Center(
                                    child: Column(
                                      children: [
                                        Text('SLIP GAJI KARYAWAN', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
                                        Text('Periode: ${DateFormat('MMMM yyyy').format(DateTime.now())}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                                      ],
                                    ),
                                  ),
                                  Divider(thickness: 2, color: Colors.grey.shade800, height: 32),
                                  
                                  _buildSectionTitle('Data Karyawan'),
                                  _buildDataRow('Nama', user['username'] ?? 'N/A'),
                                  _buildDataRow('ID Karyawan', user['id']?.toString() ?? 'N/A'),
                                  SizedBox(height: 24),
                                  
                                  _buildSectionTitle('Rincian Gaji'),
                                  _buildDataRow('Gaji Pokok', _formatCurrency(data['total_gaji'])),
                                  _buildDataRow('Bonus', '+ ${_formatCurrency(data['total_bonus'])}', valueColor: Colors.purple.shade600),
                                  _buildDataRow('Cashbon', '- ${_formatCurrency(data['total_cashbon'])}', valueColor: Colors.orange.shade600),
                                  _buildDataRow('Potongan (Izin/Sakit)', '- ${_formatCurrency(data['total_potongan'])}', valueColor: Colors.red.shade600),
                                  
                                  SizedBox(height: 16),
                                  Container(
                                    padding: EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('GAJI BERSIH', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                                        Text(_formatCurrency(data['gaji_bersih']), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 24),
                                  
                                  _buildSectionTitle('Informasi Pencairan'),
                                  _buildDataRow('Bank Tujuan', user['bank_tujuan'] ?? 'N/A'),
                                  _buildDataRow('Nomor Rekening', user['nomor_rekening'] ?? 'N/A'),
                                  _buildDataRow('Tanggal Pencairan', data['estimasi_cair'] ?? 'N/A'),
                                  
                                  SizedBox(height: 32),
                                  Divider(color: Colors.grey.shade300),
                                  Center(
                                    child: Column(
                                      children: [
                                        Text('Slip ini dibuat secara otomatis oleh sistem dan berlaku sebagai bukti penggajian.', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                                        SizedBox(height: 4),
                                        Text('Tanggal Cetak: ${DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now())}', style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: _isLoading 
                              ? Center(child: CircularProgressIndicator(color: Colors.white))
                              : (!_isSent 
                                  ? ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        minimumSize: Size(double.infinity, 50),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                        elevation: 8,
                                        shadowColor: Colors.green.withOpacity(0.5),
                                      ),
                                      onPressed: _showConfirmationModal,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                                          SizedBox(width: 8),
                                          Text('KONFIRMASI SLIP GAJI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                                        ],
                                      ),
                                    )
                                  : Column(
                                      children: [
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.blue,
                                            minimumSize: Size(double.infinity, 50),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                            elevation: 8,
                                            shadowColor: Colors.blue.withOpacity(0.5),
                                          ),
                                          onPressed: _generateAndDownloadPdf, // Reuse generation logic for download
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.download_outlined, color: Colors.white, size: 20),
                                              SizedBox(width: 8),
                                              Text('DOWNLOAD SLIP', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                                            ],
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text('✓ Slip sudah dikirim ke cloud', style: TextStyle(color: Colors.white70, fontSize: 10)),
                                        Text('File: $_sentFilename', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10)),
                                        Text('Tanggal: $_sentDate', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10)),
                                      ],
                                    )
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87, letterSpacing: 1.1)),
        SizedBox(height: 4),
        Container(height: 2, width: double.infinity, color: Colors.grey.shade200),
        SizedBox(height: 12),
      ],
    );
  }

  Widget _buildDataRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 14, fontWeight: FontWeight.w500)),
          Text(value, style: TextStyle(color: valueColor ?? Colors.black87, fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
