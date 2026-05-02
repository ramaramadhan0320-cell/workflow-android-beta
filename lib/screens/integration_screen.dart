import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../api_service.dart';
import '../widgets/glass_container.dart';
import '../widgets/app_drawer.dart';
import 'monitor_webview_screen.dart';

class IntegrationScreen extends StatefulWidget {
  @override
  _IntegrationScreenState createState() => _IntegrationScreenState();
}

class _IntegrationScreenState extends State<IntegrationScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _summary = {'total_devices': 0, 'online_devices': 0, 'today_attendance': 0};
  List<dynamic> _devices = [];
  List<dynamic> _activities = [];

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  Future<void> _fetchAllData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiService.getIotSummary(),
        ApiService.getIotDevices(),
        ApiService.getIotActivities(),
      ]);

      if (results[0]['status'] == 200) _summary = results[0]['data'];
      if (results[1]['status'] == 200) _devices = results[1]['data'];
      if (results[2]['status'] == 200) _activities = results[2]['data'];
    } catch (e) {
      _showSnack('Gagal memuat data: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshStatus() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.refreshIotDevices();
      _showSnack(res['message'] ?? 'Berhasil memperbarui status perangkat');
      await _fetchAllData();
    } catch (e) {
      _showSnack('Gagal refresh: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.redAccent : Colors.green,
      behavior: SnackBarBehavior.floating,
      duration: Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    String todayDate = DateFormat('dd/MM/yyyy').format(DateTime.now());

    return Scaffold(
      drawer: AppDrawer(currentRoute: 'integration'),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(image: AssetImage('assets/images/bg.jpg'), fit: BoxFit.cover),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HEADER Section
                  Padding(
                    padding: const EdgeInsets.fromLTRB(25, 20, 25, 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Builder(
                          builder: (context) => IconButton(
                            icon: Icon(Icons.menu, color: Colors.white, size: 28),
                            onPressed: () => Scaffold.of(context).openDrawer(),
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(),
                          ),
                        ),
                        SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Integrasi IoT', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                              Text('Kelola perangkat dan sensor IoT Anda', style: TextStyle(color: Colors.white60, fontSize: 13)),
                            ],
                          ),
                        ),
                        Text(todayDate, style: TextStyle(color: Colors.white38, fontSize: 12)),
                      ],
                    ),
                  ),

                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      children: [
                        // RINGKASAN STATUS Section
                        SizedBox(height: 10),
                        _buildRingkasanStatus(),

                        // PERANGKAT TERDAFTAR Section
                        SizedBox(height: 20),
                        _buildPerangkatTerdaftar(),

                        // AKTIVITAS TERBARU Section
                        SizedBox(height: 20),
                        _buildAktivitasTerbaru(),
                        SizedBox(height: 100),
                      ],
                    ),
                  ),
                ],
              ),
              if (_isLoading)
                Container(
                  color: Colors.black26,
                  child: Center(child: CircularProgressIndicator(color: Colors.white)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRingkasanStatus() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ringkasan Status', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
        SizedBox(height: 12),
        _buildSummaryCard(
          _summary['total_devices'].toString(),
          'Total Device',
          'Terdaftar',
          Colors.greenAccent,
        ),
        SizedBox(height: 10),
        _buildSummaryCard(
          _summary['online_devices'].toString(),
          'Device Online',
          'Terhubung',
          Colors.blueAccent,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String value, String title, String subtitle, Color color) {
    return GlassContainer(
      padding: EdgeInsets.symmetric(horizontal: 25, vertical: 15),
      child: Row(
        children: [
          Text(value, style: TextStyle(color: color, fontSize: 42, fontWeight: FontWeight.bold)),
          SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
              Text(subtitle, style: TextStyle(color: Colors.white38, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerangkatTerdaftar() {
    return GlassContainer(
      padding: EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Perangkat Terdaftar', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              Row(
                children: [
                  _buildSmallActionBtn(Icons.sync, 'REFRESH', Colors.blueAccent, _refreshStatus),
                  SizedBox(width: 8),
                  _buildSmallActionBtn(Icons.add, 'TAMBAH', Colors.greenAccent, _showAddDeviceDialog),
                ],
              ),
            ],
          ),
          SizedBox(height: 15),
          // HEADER TABLE-LIKE
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('DEVICE', style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Text('STATUS', style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold))),
                Expanded(flex: 2, child: Text('AKSI', style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          Divider(color: Colors.white10),
          ..._devices.map((d) => _buildDeviceRow(d)).toList(),
          if (_devices.isEmpty && !_isLoading) Padding(
            padding: const EdgeInsets.all(20.0),
            child: Center(child: Text('Belum ada perangkat', style: TextStyle(color: Colors.white24, fontStyle: FontStyle.italic))),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallActionBtn(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: color.withOpacity(0.8), borderRadius: BorderRadius.circular(8)),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 14),
            SizedBox(width: 4),
            Text(label, style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceRow(dynamic device) {
    final bool isOnline = device['status'] == 'online';
    final String lastUpdate = device['last_seen'] != null ? _formatLastUpdate(device['last_seen']) : '-';

    return Container(
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 5),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Row(
        children: [
          // Device Info
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device['device_name'], style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                Text(device['device_ip'], style: TextStyle(color: Colors.white38, fontSize: 10)),
                Text(device['location'], style: TextStyle(color: Colors.white24, fontSize: 9)),
              ],
            ),
          ),
          // Status
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: isOnline ? Colors.greenAccent : Colors.redAccent, shape: BoxShape.circle)),
                    SizedBox(width: 6),
                    Text(isOnline ? 'ONLINE' : 'OFFLINE', style: TextStyle(color: isOnline ? Colors.greenAccent : Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
                Text(lastUpdate, style: TextStyle(color: Colors.white24, fontSize: 8)),
              ],
            ),
          ),
          // Actions
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildIconBtn(Icons.monitor, Colors.blueAccent, onTap: () {
                  final String url = "http://${device['device_ip']}:${device['device_port']}";
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MonitorWebViewScreen(url: url, title: 'Monitoring ${device['device_name']}'),
                    ),
                  );
                }),
                SizedBox(width: 2),
                _buildIconBtn(Icons.sensors, Colors.greenAccent, onTap: _refreshStatus),
                SizedBox(width: 2),
                _buildIconBtn(Icons.delete, Colors.redAccent, onTap: () => _confirmDelete(device)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconBtn(IconData icon, Color color, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: GlassContainer(
        padding: EdgeInsets.all(4),
        borderRadius: 6,
        color: color.withOpacity(0.4),
        borderColor: color.withOpacity(0.6),
        child: Icon(icon, color: Colors.white, size: 14),
      ),
    );
  }

  void _confirmDelete(dynamic device) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF1a264a),
        title: Text('Hapus Perangkat?', style: TextStyle(color: Colors.white)),
        content: Text('Apakah Anda yakin ingin menghapus ${device['device_name']}?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Batal', style: TextStyle(color: Colors.white54))),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _removeDevice(device['id'].toString());
            },
            child: Text('Hapus', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  Widget _buildAktivitasTerbaru() {
    return GlassContainer(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Aktivitas Terbaru', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 30),
          Center(
            child: Column(
              children: [
                Icon(Icons.waves, color: Colors.white10, size: 48),
                SizedBox(height: 10),
                Text('Belum ada aktivitas', style: TextStyle(color: Colors.white24, fontSize: 14)),
              ],
            ),
          ),
          SizedBox(height: 20),
        ],
      ),
    );
  }

  String _formatLastUpdate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('HH.mm\ndd/M/yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  void _showAddDeviceDialog() {
    final ipController = TextEditingController();
    final nameController = TextEditingController();
    final portController = TextEditingController(text: '80');
    final locController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF1a264a),
        title: Text('Tambah Device', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDialogField(ipController, 'IP Address'),
            _buildDialogField(nameController, 'Nama Device'),
            _buildDialogField(portController, 'Port', isNum: true),
            _buildDialogField(locController, 'Lokasi'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Batal', style: TextStyle(color: Colors.white54))),
          TextButton(
            onPressed: () async {
              if (ipController.text.isEmpty) return;
              await ApiService.addIotDevice({
                'device_ip': ipController.text,
                'device_name': nameController.text,
                'device_port': portController.text,
                'location': locController.text,
              });
              Navigator.pop(context);
              _fetchAllData();
            },
            child: Text('Simpan', style: TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogField(TextEditingController controller, String label, {bool isNum = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNum ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white38, fontSize: 12),
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
      ),
    );
  }

  Future<void> _removeDevice(String id) async {
    await ApiService.removeIotDevice(id);
    _fetchAllData();
  }
}
