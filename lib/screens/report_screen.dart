import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:open_filex/open_filex.dart';
import 'package:permission_handler/permission_handler.dart';
import 'report_list_screen.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../api_service.dart';
import '../widgets/glass_container.dart';
import 'csv_viewer_screen.dart';


class ReportScreen extends StatefulWidget {
  @override
  _ReportScreenState createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  Map<String, dynamic>? _data;
  DateTime _selectedDate = DateTime.now();
  late TabController _tabController;

  final _namaCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();
  final _modalCtrl = TextEditingController();
  String _tipe = 'masuk';
  String? _targetUserId;
  bool _isSubmitting = false;
  
  bool _showRefreshButton = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchReport();
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification && notification.metrics.axis == Axis.vertical) {
      if (notification.scrollDelta! > 0) {
        if (_showRefreshButton) setState(() => _showRefreshButton = false);
      } else if (notification.scrollDelta! < -5) {
        if (!_showRefreshButton) setState(() => _showRefreshButton = true);
      }
    }
    return false;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _namaCtrl.dispose();
    _hargaCtrl.dispose();
    _modalCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchReport() async {
    setState(() => _isLoading = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final res = await ApiService.getDailyReport(date: dateStr);
      if (res['status'] == 200) {
        setState(() {
          _data = res['data'];
          _modalCtrl.text = _fmt(_data?['summary']?['modal_awal'] ?? 0);
        });
      } else {
        _showSnack(res['message'] ?? 'Gagal memuat data', isError: true);
      }
    } catch (e) {
      _showSnack('Format data tidak valid (Internal Server Error)', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.redAccent : Colors.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  String _fmt(dynamic amount) {
    num v = 0;
    if (amount is num) v = amount;
    else if (amount is String) v = num.tryParse(amount) ?? 0;
    return NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0).format(v).trim();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(primary: Colors.blueAccent, surface: Color(0xFF1a264a)),
          dialogBackgroundColor: Color(0xFF1a264a),
        ),
        child: child!,
      ),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      _fetchReport();
    }
  }

  Future<void> _saveModalAwal() async {
    final val = int.tryParse(_modalCtrl.text.replaceAll('.', ''));
    if (val == null || val < 0) {
      _showSnack('Masukkan nilai yang valid', isError: true);
      return;
    }
    setState(() => _isSubmitting = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final res = await ApiService.updateModalAwal(val, dateStr);
    setState(() => _isSubmitting = false);
    if (res['status'] == 200) {
      _showSnack('Modal awal tersimpan');
      _fetchReport();
    } else {
      _showSnack(res['message'] ?? 'Gagal', isError: true);
    }
  }

  Future<void> _addTransaction() async {
    final nama = _namaCtrl.text.trim();
    final harga = int.tryParse(_hargaCtrl.text.replaceAll('.', ''));
    
    if (harga == null || harga <= 0) {
      _showSnack('Masukkan nominal yang valid', isError: true);
      return;
    }

    if ((_tipe == 'masuk' || _tipe == 'keluar') && nama.isEmpty) {
      _showSnack('Isi nama transaksi', isError: true);
      return;
    }

    if ((_tipe == 'cashbon' || _tipe == 'bonus') && _targetUserId == null) {
      _showSnack('Pilih karyawan terlebih dahulu', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final res = await ApiService.addTransaction(
      tipe: _tipe, 
      nama: nama, 
      harga: harga, 
      tanggal: dateStr,
      targetUserId: _targetUserId
    );
    setState(() => _isSubmitting = false);
    if (res['status'] == 200) {
      _showSnack('Transaksi ditambahkan');
      _namaCtrl.clear();
      _hargaCtrl.clear();
      setState(() => _targetUserId = null);
      FocusScope.of(context).unfocus();
      _fetchReport();
    } else {
      _showSnack(res['message'] ?? 'Gagal', isError: true);
    }
  }

  Future<void> _deleteTransaction(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Column(
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.red[50], shape: BoxShape.circle),
              child: Icon(Icons.delete_outline, color: Colors.red, size: 32),
            ),
            SizedBox(height: 16),
            Text('Hapus Transaksi?', style: TextStyle(color: Color(0xFF1a1f36), fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Text('Tindakan ini tidak dapat dibatalkan.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('BATAL', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF1a1f36),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('HAPUS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final res = await ApiService.deleteReportTransaction(id);
    if (res['status'] == 200) {
      _showSnack('Transaksi dihapus');
      _fetchReport();
    } else {
      _showSnack(res['message'] ?? 'Gagal', isError: true);
    }
  }

  Future<void> _downloadReport() async {
    try {
      if (Platform.isAndroid) {
        try {
          var status = await Permission.storage.request();
          if (!status.isGranted) {
             await Permission.manageExternalStorage.request();
          }
        } catch (e) {
          debugPrint("Permission handler error: $e");
          if (e.toString().contains("MissingPluginException")) {
             _showSnack('Plugin error: Silakan STOP dan START ulang aplikasi (Cold Restart) untuk mengaktifkan fitur download.', isError: true);
             return;
          }
        }
      }

      _showSnack('Mengunduh laporan...');
      
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? '';
      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final url = ApiService.getReportExportUrl(dateStr, userId);

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final directory = await getExternalStorageDirectory();
        if (directory == null) {
          _showSnack('Gagal menemukan folder penyimpanan', isError: true);
          return;
        }

        final fileName = 'Report_${_selectedDate.toIso8601String().split('T')[0]}.xls';
        final filePath = "${directory.path}/$fileName";
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);

        _showSnack('Laporan berhasil diunduh');
        try {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CsvViewerScreen(
                filePath: filePath,
                title: fileName,
              ),
            ),
          );
        } catch (e) {
          _showSnack('File tersimpan, tapi gagal membuka otomatis');
        }
      } else {
        _showSnack('Gagal mengunduh file (Server Error)', isError: true);
      }
    } catch (e) {
      _showSnack('Error: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _data == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(image: AssetImage('assets/images/bg.jpg'), fit: BoxFit.cover),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildTabBar(),
              Expanded(
                child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildSummaryTab(),
                          _buildTransactionsTab(),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(icon: Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('DAILY REPORT', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            Text(DateFormat('EEEE, d MMM yyyy').format(_selectedDate), style: TextStyle(color: Colors.white60, fontSize: 11)),
          ]),
          Spacer(),
          GestureDetector(
            onTap: _selectDate,
            child: GlassContainer(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              borderRadius: 12,
              child: Row(children: [
                Icon(Icons.calendar_today, color: Colors.white70, size: 14),
                SizedBox(width: 6),
                Text(DateFormat('dd/MM/yy').format(_selectedDate), style: TextStyle(color: Colors.white, fontSize: 12)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: GlassContainer(
        padding: EdgeInsets.all(4),
        borderRadius: 16,
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white38,
          labelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          tabs: [
            Tab(icon: Icon(Icons.analytics_outlined, size: 18), text: 'SUMMARY'),
            Tab(icon: Icon(Icons.receipt_long_outlined, size: 18), text: 'TRANSAKSI'),
          ],
        ),
      ),
    );
  }

  // ── TAB 1: SUMMARY ──────────────────────────────────────────────────────────
  Widget _buildSummaryTab() {
    final summary = _data?['summary'];
    final att = _data?['attendance'];
    final saldo = summary?['saldo'] ?? 0;
    final isPositive = (saldo is num) ? saldo >= 0 : true;

    return RefreshIndicator(
      onRefresh: _fetchReport,
      color: Colors.blueAccent,
      backgroundColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.all(16),
      children: [
        GlassContainer(
          padding: EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('MODAL AWAL', style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _modalCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, CurrencyInputFormatter()],
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  decoration: _inputDeco('0', prefix: 'Rp '),
                ),
              ),
              SizedBox(width: 8),
              GestureDetector(
                onTap: _isSubmitting ? null : _saveModalAwal,
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.blue, Colors.blueAccent]), borderRadius: BorderRadius.circular(12)),
                  child: _isSubmitting
                      ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Icon(Icons.check, color: Colors.white, size: 20),
                ),
              ),
            ]),
          ]),
        ),
        SizedBox(height: 16),

        Row(children: [
          Expanded(child: _buildMiniStat('UANG MASUK', summary?['total_masuk'], Colors.greenAccent, Icons.arrow_upward)),
          SizedBox(width: 12),
          Expanded(child: _buildMiniStat('UANG KELUAR', summary?['total_keluar'], Colors.redAccent, Icons.arrow_downward)),
        ]),
        SizedBox(height: 16),

        GlassContainer(
          padding: EdgeInsets.all(24),
          child: Column(children: [
            Text('SALDO AKHIR (BALANCE)', style: TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 2)),
            SizedBox(height: 12),
            Text('Rp ${_fmt(saldo)}', style: TextStyle(color: isPositive ? Colors.greenAccent : Colors.redAccent, fontSize: 32, fontWeight: FontWeight.w900)),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: (isPositive ? Colors.green : Colors.red).withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(isPositive ? 'SURPLUS' : 'DEFISIT', style: TextStyle(color: isPositive ? Colors.greenAccent : Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
        SizedBox(height: 16),

        GlassContainer(
          padding: EdgeInsets.all(16),
          child: Row(children: [
            Stack(alignment: Alignment.center, children: [
              SizedBox(width: 60, height: 60, child: CircularProgressIndicator(value: (att?['percentage'] ?? 0) / 100, strokeWidth: 6, backgroundColor: Colors.white12, color: Colors.blueAccent, strokeCap: StrokeCap.round)),
              Text('${att?['percentage']}%', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ]),
            SizedBox(width: 20),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('KEHADIRAN HARI INI', style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  _miniAtt('Hadir', att?['hadir'], Colors.greenAccent),
                  _miniAtt('Sakit', att?['sakit'], Colors.orangeAccent),
                  _miniAtt('Alfa', att?['alfa'], Colors.redAccent),
                ]),
              ]),
            ),
          ]),
        ),

        SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: _downloadReport,
          icon: Icon(Icons.download_for_offline, size: 20),
          label: Text('DOWNLOAD LAPORAN'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF1a1f36),
            padding: EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ReportListScreen())),
          icon: Icon(Icons.list_alt, size: 20),
          label: Text('LIHAT RIWAYAT LAPORAN'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: BorderSide(color: Colors.white24),
            padding: EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ],
    ),
    );
  }

  Widget _miniAtt(String label, dynamic val, Color color) => Column(children: [
    Text(val.toString(), style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
    Text(label, style: TextStyle(color: Colors.white38, fontSize: 9)),
  ]);

  Widget _buildMiniStat(String label, dynamic value, Color color, IconData icon) {
    return GlassContainer(
      padding: EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color, size: 14),
          SizedBox(width: 4),
          Text(label, style: TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
        ]),
        SizedBox(height: 8),
        FittedBox(child: Text('Rp ${_fmt(value)}', style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold))),
      ]),
    );
  }

  // ── TAB 2: TRANSAKSI ────────────────────────────────────────────────────────
  Widget _buildTransactionsTab() {
    final transactions = _data?['transactions'] as List? ?? [];
    final users = _data?['users'] as List? ?? [];

    return RefreshIndicator(
      onRefresh: _fetchReport,
      color: Colors.blueAccent,
      backgroundColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // Bagian Tambah Transaksi yang Lebih Modern
          Text('TAMBAH TRANSAKSI', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
          SizedBox(height: 12),
          GlassContainer(
            padding: EdgeInsets.all(16),
            borderRadius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Type Picker (Roll/Dropdown Style)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _tipe,
                      dropdownColor: Color(0xFF1a264a),
                      icon: Icon(Icons.unfold_more, color: _getTypeColor()),
                      items: [
                        _rollItem('masuk', 'Uang Masuk (Income)', Icons.add_circle, Colors.greenAccent),
                        _rollItem('keluar', 'Uang Keluar (Expense)', Icons.remove_circle, Colors.redAccent),
                        _rollItem('cashbon', 'Pinjaman (Cashbon)', Icons.account_balance_wallet, Colors.orangeAccent),
                        _rollItem('bonus', 'Bonus / Reward', Icons.stars, Colors.orangeAccent),
                      ],
                      onChanged: (v) => setState(() { 
                        _tipe = v!; 
                        _targetUserId = null; 
                        _namaCtrl.clear();
                      }),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                
                // Input Section based on Type
                if (_tipe == 'masuk' || _tipe == 'keluar')
                  TextField(
                    controller: _namaCtrl, 
                    style: TextStyle(color: Colors.white, fontSize: 14), 
                    decoration: _inputDeco('Keterangan / Nama Transaksi', icon: Icons.edit_note)
                  )
                else
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _targetUserId,
                        hint: Text('Pilih Karyawan', style: TextStyle(color: Colors.white24, fontSize: 13)),
                        dropdownColor: Color(0xFF1a264a),
                        icon: Icon(Icons.person_search, color: Colors.blueAccent, size: 20),
                        items: users.map<DropdownMenuItem<String>>((u) => DropdownMenuItem(
                          value: u['id'].toString(),
                          child: Text(u['username'], style: TextStyle(color: Colors.white, fontSize: 14)),
                        )).toList(),
                        onChanged: (v) => setState(() => _targetUserId = v),
                      ),
                    ),
                  ),

                SizedBox(height: 12),
                
                // Nominal Input with Log Indicator (+/-)
                Row(
                  children: [
                    Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: _getTypeColor().withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _getTypeColor().withOpacity(0.3)),
                      ),
                      child: Center(
                        child: Text(
                          _getTypeSymbol(),
                          style: TextStyle(color: _getTypeColor(), fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _hargaCtrl, 
                        keyboardType: TextInputType.number, 
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly, CurrencyInputFormatter()],
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), 
                        decoration: _inputDeco('Nominal', prefix: 'Rp ')
                      )
                    ),
                  ],
                ),
                
                SizedBox(height: 20),
                
                // Save Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _addTransaction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _getTypeColor().withOpacity(0.8),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: _isSubmitting 
                      ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_outline, size: 18),
                            SizedBox(width: 8),
                            Text('SIMPAN TRANSAKSI', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
                          ],
                        ),
                  ),
                ),
              ],
            ),
          ),
          
          SizedBox(height: 24),
          Text('RIWAYAT TRANSAKSI', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
          SizedBox(height: 12),
          
          // List Transaksi di dalam satu Container
          if (transactions.isEmpty)
            GlassContainer(
              padding: EdgeInsets.all(40),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.receipt_long, color: Colors.white12, size: 48),
                    SizedBox(height: 16),
                    Text('Belum ada transaksi hari ini', style: TextStyle(color: Colors.white38, fontSize: 13)),
                  ],
                ),
              ),
            )
          else
            GlassContainer(
              padding: EdgeInsets.all(8),
              borderRadius: 22,
              child: Column(
                children: [
                  for (int i = 0; i < transactions.length; i++) ...[
                    _buildHistoryItem(transactions[i]),
                    if (i < transactions.length - 1) 
                      Divider(color: Colors.white.withOpacity(0.05), height: 1, indent: 60),
                  ],
                ],
              ),
            ),
          SizedBox(height: 40),
            SizedBox(height: 20),
        ],
      ),
    );
  }

  DropdownMenuItem<String> _rollItem(String val, String label, IconData icon, Color color) {
    return DropdownMenuItem(
      value: val,
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          SizedBox(width: 12),
          Text(label, style: TextStyle(color: Colors.white, fontSize: 14)),
        ],
      ),
    );
  }

  Color _getTypeColor() {
    switch (_tipe) {
      case 'masuk': return Colors.greenAccent;
      case 'keluar': return Colors.redAccent;
      case 'cashbon': return Colors.orangeAccent;
      case 'bonus': return Colors.orangeAccent;
      default: return Colors.blueAccent;
    }
  }

  String _getTypeSymbol() {
    switch (_tipe) {
      case 'masuk': return '+';
      case 'keluar': return '-';
      case 'cashbon': return '-';
      case 'bonus': return '+';
      default: return '?';
    }
  }

  Widget _buildHistoryItem(Map t) {
    final type = t['type'].toString().toLowerCase();
    Color color = Colors.greenAccent;
    IconData icon = Icons.add_circle_outline;
    String prefix = '+';

    if (type == 'keluar') {
      color = Colors.redAccent;
      icon = Icons.remove_circle_outline;
      prefix = '-';
    } else if (type == 'cashbon' || type == 'bonus') {
      color = Colors.orangeAccent;
      icon = type == 'cashbon' ? Icons.account_balance_wallet : Icons.stars;
      prefix = type == 'cashbon' ? '-' : '+';
    }

    String timeStr = t['time'] ?? '';
    bool showTime = timeStr.isNotEmpty && timeStr != '00:00';

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: (type == 'cashbon' || type == 'bonus')
                  ? ((t['profile'] != null && t['profile'].toString().isNotEmpty)
                      ? Image.network(
                          '${ApiService.baseUrl}/profile-photo/${t['profile']}',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => _buildInitial(t['username'] ?? 'U', color),
                        )
                      : _buildInitial(t['username'] ?? 'U', color))
                  : Icon(icon, color: color, size: 18),
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t['title'] ?? '-', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                SizedBox(height: 4),
                Row(
                  children: [
                    if (showTime) ...[
                      Text(timeStr, style: TextStyle(color: Colors.white38, fontSize: 10)),
                      Text(' • ', style: TextStyle(color: Colors.white24)),
                    ],
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(4)),
                      child: Text(t['source'].toString().toUpperCase(), style: TextStyle(color: Colors.white60, fontSize: 8, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            children: [
              Text('$prefix ${_fmt(t['amount'])}', style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 18)),
              SizedBox(width: 12),
              if (t['source'] != 'payment')
                GestureDetector(
                  onTap: () => _deleteTransaction(t['id']),
                  child: Container(
                    padding: EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.redAccent.withOpacity(0.2)),
                    ),
                    child: Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                  ),
                )
              else
                SizedBox(width: 34), // Matches Container (20 icon + 12 padding + 2 border)
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDeco(String hint, {String? prefix, IconData? icon}) => InputDecoration(
    hintText: hint,
    prefixText: prefix,
    prefixIcon: icon != null ? Icon(icon, color: Colors.white38, size: 18) : null,
    prefixStyle: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    hintStyle: TextStyle(color: Colors.white24, fontSize: 13),
    filled: true,
    fillColor: Colors.white.withOpacity(0.05),
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white12)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white12)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blueAccent.withOpacity(0.5))),
    isDense: true,
  );


  Widget _buildInitial(String name, Color color) {
    String initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    return Center(
      child: Text(
        initial,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );
  }
}

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) return newValue.copyWith(text: '');
    String onlyDigits = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
    if (onlyDigits.isEmpty) return newValue.copyWith(text: '');
    
    double value = double.parse(onlyDigits);
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0);
    String newText = formatter.format(value).trim();
    
    return newValue.copyWith(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}
