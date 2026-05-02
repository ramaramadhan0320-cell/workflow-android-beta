import 'package:flutter/material.dart';
import '../widgets/glass_container.dart';
import 'package:intl/intl.dart';
import '../api_service.dart';

class PaymentDetailScreen extends StatefulWidget {
  final List<dynamic> initialCashbon;
  final List<dynamic> initialBonus;
  final Map<String, dynamic> initialUser;

  PaymentDetailScreen({
    required this.initialCashbon,
    required this.initialBonus,
    required this.initialUser,
  });

  @override
  _PaymentDetailScreenState createState() => _PaymentDetailScreenState();
}

class _PaymentDetailScreenState extends State<PaymentDetailScreen> {
  late List<dynamic> cashbon;
  late List<dynamic> bonus;
  late Map<String, dynamic> user;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    cashbon = widget.initialCashbon;
    bonus = widget.initialBonus;
    user = widget.initialUser;
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.getSalarySummary();
      if (res['status'] == 200) {
        setState(() {
          cashbon = res['data']['cashbon'] ?? [];
          bonus = res['data']['bonus'] ?? [];
          user = res['data']['user'] ?? {};
        });
      }
    } catch (e) {
      debugPrint('Refresh error: $e');
    } finally {
      setState(() => _isLoading = false);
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
    double totalCashbon = cashbon.fold(0, (sum, item) => sum + (num.tryParse(item['nominal'].toString()) ?? 0));
    double totalBonus = bonus.fold(0, (sum, item) => sum + (num.tryParse(item['nominal'].toString()) ?? 0));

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
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      'Rincian Bonus & Cashbon',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    Spacer(),
                    if (_isLoading)
                      SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white38)),
                  ],
                ),
              ),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshData,
                  color: Colors.blueAccent,
                  child: _isLoading && cashbon.isEmpty && bonus.isEmpty
                    ? Center(child: CircularProgressIndicator(color: Colors.blueAccent))
                    : SingleChildScrollView(
                        physics: AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(16, 8, 16, 40),
                        child: Column(
                          children: [
                            // Summary Header Card
                            GlassContainer(
                              padding: EdgeInsets.symmetric(vertical: 32, horizontal: 24),
                              borderRadius: 30,
                              child: Column(
                                children: [
                                  Text(
                                    'TOTAL BERSIH (BONUS - CASHBON)',
                                    style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    _formatCurrency(totalBonus - totalCashbon),
                                    style: TextStyle(
                                      color: (totalBonus - totalCashbon) >= 0 ? Colors.greenAccent : Colors.redAccent,
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: -1,
                                    ),
                                  ),
                                  Divider(color: Colors.white10, height: 40, thickness: 1),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: [
                                      _buildSummaryItem('Total Bonus', totalBonus, Colors.greenAccent),
                                      Container(width: 1, height: 40, color: Colors.white10),
                                      _buildSummaryItem('Total Cashbon', totalCashbon, Colors.redAccent),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            
                            SizedBox(height: 32),
                            
                            // Cashbon Section
                            _buildSection(
                              title: 'Daftar Cashbon',
                              total: totalCashbon,
                              items: cashbon,
                              accentColor: Colors.redAccent,
                              icon: Icons.account_balance_wallet_outlined,
                            ),
                            
                            SizedBox(height: 32),
                            
                            // Bonus Section
                            _buildSection(
                              title: 'Daftar Bonus',
                              total: totalBonus,
                              items: bonus,
                              accentColor: Colors.greenAccent,
                              icon: Icons.stars_outlined,
                            ),
                            
                            SizedBox(height: 20),
                            Text(
                              'Tarik ke bawah untuk memuat ulang data',
                              style: TextStyle(color: Colors.white12, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.white38, fontSize: 11)),
        SizedBox(height: 6),
        Text(_formatCurrency(amount), style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required double total,
    required List<dynamic> items,
    required Color accentColor,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 12, right: 8),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(color: accentColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: accentColor, size: 16),
              ),
              SizedBox(width: 10),
              Text(
                title.toUpperCase(),
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.8),
              ),
              Spacer(),
              Text(
                _formatCurrency(total),
                style: TextStyle(color: accentColor, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        GlassContainer(
          padding: EdgeInsets.all(8),
          borderRadius: 24,
          child: items.isEmpty
              ? Container(
                  height: 140,
                  width: double.infinity,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: Colors.white10, size: 40),
                        SizedBox(height: 12),
                        Text('Belum ada riwayat $title', style: TextStyle(color: Colors.white24, fontSize: 12)),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(flex: 3, child: Text('TANGGAL', style: TextStyle(color: Colors.white24, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1))),
                          Expanded(flex: 4, child: Text('KETERANGAN', style: TextStyle(color: Colors.white24, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1))),
                          Expanded(flex: 3, child: Text('NOMINAL', textAlign: TextAlign.right, style: TextStyle(color: Colors.white24, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1))),
                        ],
                      ),
                    ),
                    Divider(color: Colors.white12, height: 1, indent: 16, endIndent: 16),
                    for (int i = 0; i < items.length; i++) ...[
                      _buildDetailItem(items[i], accentColor),
                      if (i < items.length - 1)
                        Divider(color: Colors.white.withOpacity(0.05), height: 1, indent: 16, endIndent: 16),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildDetailItem(Map<String, dynamic> item, Color accentColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              item['tanggal'] != null ? DateFormat('dd/MM/yyyy').format(DateTime.parse(item['tanggal'])) : '-',
              style: TextStyle(color: Colors.blueAccent.withOpacity(0.8), fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              item['nama_transaksi'] ?? user['username']?.toString().toUpperCase() ?? '-',
              style: TextStyle(color: Colors.white70, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              _formatCurrency(item['nominal']),
              textAlign: TextAlign.right,
              style: TextStyle(color: accentColor, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
