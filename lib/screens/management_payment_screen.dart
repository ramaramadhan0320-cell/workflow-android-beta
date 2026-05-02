import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import '../api_service.dart';
import '../widgets/glass_container.dart';
import '../widgets/app_drawer.dart';

class ManagementPaymentScreen extends StatefulWidget {
  @override
  _ManagementPaymentScreenState createState() =>
      _ManagementPaymentScreenState();
}

class _ManagementPaymentScreenState extends State<ManagementPaymentScreen> {
  bool _isLoading = true;
  List<dynamic> _paymentData = [];
  String _withdrawalDate = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await ApiService.getPaymentManagementList();
      if (res['status'] == 200) {
        setState(() {
          _paymentData = res['data'];
          _withdrawalDate = res['withdrawal_date'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = res['message'] ?? 'Gagal memuat data';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Terjadi kesalahan koneksi: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleAcc(Map<String, dynamic> item) async {
    final userId = item['user_id'].toString();
    final isInAcc = item['is_in_acc'];

    setState(() => _isLoading = true);

    try {
      final res = isInAcc
          ? await ApiService.moveSlipFromAcc(userId)
          : await ApiService.moveSlipToAcc(userId);

      if (res['status'] == 200) {
        _showSnack(res['message'] ?? 'Berhasil diperbarui');
        _fetchData();
      } else {
        _showSnack(res['message'] ?? 'Gagal memperbarui', isError: true);
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showSnack('Error: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _flushSlip(String userId) async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.flushSlipData(userId);
      if (res['status'] == 200) {
        _showSnack(res['message']);
        _fetchData();
      } else {
        _showSnack(res['message'], isError: true);
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showSnack('Error: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleBypass(String userId, bool currentBypass) async {
    setState(() => _isLoading = true);
    try {
      final res = currentBypass
          ? await ApiService.resetBypass(userId)
          : await ApiService.bypassWithdrawal(userId);

      if (res['status'] == 200) {
        _showSnack(res['message']);
        _fetchData();
      } else {
        _showSnack(res['message'], isError: true);
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showSnack('Error: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _previewSlip(String userId, String filename) async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.getSlipPreview(userId, filename);
      if (res['status'] == 200) {
        final bytes = base64Decode(res['data']['base64']);
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/preview_$filename');
        await file.writeAsBytes(bytes);

        setState(() => _isLoading = false);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Scaffold(
              appBar: AppBar(
                title: Text(
                  'PREVIEW SLIP: $filename',
                  style: TextStyle(fontSize: 14),
                ),
                backgroundColor: Color(0xFF1a1f36),
              ),
              body: PDFView(filePath: file.path),
            ),
          ),
        );
      } else {
        _showSnack(res['message'], isError: true);
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showSnack('Error: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatCurrency(dynamic val) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(val);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      drawer: AppDrawer(currentRoute: 'management_payment'),
      appBar: AppBar(
        title: Text(
          'MANAGEMENT PAYMENT',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
            fontSize: 16,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color.fromARGB(0, 255, 255, 255),
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Icon(Icons.menu, color: Colors.white),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/bg.jpg'),
                fit: BoxFit.cover,
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  if (_withdrawalDate.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      child: GlassContainer(
                        padding: EdgeInsets.all(15),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Estimasi Pencairan:',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              _withdrawalDate,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _fetchData,
                      color: Colors.blueAccent,
                      child: _paymentData.isEmpty && !_isLoading
                          ? Center(
                              child: Text(
                                'Tidak ada data',
                                style: TextStyle(color: Colors.white70),
                              ),
                            )
                          : ListView.builder(
                              padding: EdgeInsets.fromLTRB(20, 10, 20, 80),
                              itemCount: _paymentData.length,
                              itemBuilder: (context, index) {
                                final item = _paymentData[index];
                                return _buildUserCard(item);
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black45,
              child: Center(
                child: CircularProgressIndicator(color: Colors.blueAccent),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> item) {
    final bool isInAcc = item['is_in_acc'] ?? false;
    final bool slipSent = item['slip_sent'] ?? false;
    final bool hasBypass = item['has_bypass'] ?? false;
    final String userId = item['user_id'].toString();

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: GlassContainer(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.white10,
                  backgroundImage: item['profile'] != null
                      ? NetworkImage(
                          '${ApiService.baseUrl}/profile-photo/${item['profile']}',
                        )
                      : null,
                  child: item['profile'] == null
                      ? Icon(Icons.person, color: Colors.white30)
                      : null,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['full_name'],
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '@${item['username']}',
                        style: TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isInAcc
                            ? Colors.green.withOpacity(0.2)
                            : Colors.orange.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isInAcc
                              ? Colors.greenAccent.withOpacity(0.3)
                              : Colors.orangeAccent.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        isInAcc ? 'ACC' : 'WAITING',
                        style: TextStyle(
                          color: isInAcc
                              ? Colors.greenAccent
                              : Colors.orangeAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (hasBypass)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'BYPASS ACTIVE',
                          style: TextStyle(
                            color: Colors.yellowAccent,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Divider(color: Colors.white10, height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStat('Gaji Pokok', _formatCurrency(item['gaji_total'])),
                _buildStat(
                  'Potongan',
                  _formatCurrency(item['total_potongan']),
                  isRed: true,
                ),
              ],
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStat(
                  'Bonus',
                  _formatCurrency(item['total_bonus']),
                  isGreen: true,
                ),
                _buildStat(
                  'Cashbon',
                  _formatCurrency(item['total_cashbon']),
                  isRed: true,
                ),
              ],
            ),
            Divider(color: Colors.white10, height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gaji Bersih',
                      style: TextStyle(color: Colors.white, fontSize: 11),
                    ),
                    Text(
                      _formatCurrency(item['gaji_bersih']),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (!slipSent) ...[
                      // Scenario A: No data in cloud -> Show only Bypass
                      _buildGlassButton(
                        icon: hasBypass
                            ? Icons.bolt
                            : Icons.offline_bolt_outlined,
                        color: hasBypass ? Colors.yellowAccent : Colors.white24,
                        label: hasBypass ? 'RESET' : 'BYPASS',
                        onTap: () => _toggleBypass(userId, hasBypass),
                      ),
                    ] else ...[
                      // Scenario B: Data in cloud -> Bypass replaced by ACC, Flush, Preview
                      if (!isInAcc)
                        _buildGlassButton(
                          icon: Icons.visibility,
                          color: Colors.blueAccent,
                          onTap: () =>
                              _previewSlip(userId, item['slip_filename']),
                        ),
                      if (isInAcc)
                        _buildGlassButton(
                          icon: Icons.delete_sweep,
                          color: Colors.redAccent,
                          onTap: () => _flushSlip(userId),
                        ),
                      SizedBox(width: 8),
                      _buildGlassButton(
                        label: isInAcc ? 'CANCEL' : 'ACC',
                        color: isInAcc ? Colors.redAccent : Colors.greenAccent,
                        onTap: () => _toggleAcc(item),
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassButton({
    IconData? icon,
    String? label,
    required Color color,
    required VoidCallback onTap,
    EdgeInsets? padding,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: GlassContainer(
        padding: padding ?? EdgeInsets.all(8),
        borderRadius: 12,
        color: color.withOpacity(0.05),
        borderColor: color.withOpacity(0.3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) Icon(icon, color: color, size: 20),
            if (icon != null && label != null) SizedBox(width: 6),
            if (label != null)
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(
    String label,
    String value, {
    bool isRed = false,
    bool isGreen = false,
  }) {
    Color valColor = Colors.white;
    if (isRed) valColor = Colors.redAccent;
    if (isGreen) valColor = Colors.greenAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.white38, fontSize: 11)),
        Text(
          value,
          style: TextStyle(
            color: valColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}
