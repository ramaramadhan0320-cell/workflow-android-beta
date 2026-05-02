import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../api_service.dart';
import '../widgets/glass_container.dart';

class AbsensiScreen extends StatefulWidget {
  @override
  _AbsensiScreenState createState() => _AbsensiScreenState();
}

class _AbsensiScreenState extends State<AbsensiScreen> {
  List<dynamic> _history = [];
  Map<String, dynamic>? _userData;
  String? _qrPayload;
  bool _isLoading = true;
  bool _alreadyCheckedIn = false;
  String? _todayStatus;
  String? _error;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    try {
      final res = await ApiService.getAbsensiHistory();
      if (res['status'] == 200) {
        setState(() {
          _history = res['data']['history'] ?? [];
          _alreadyCheckedIn = res['data']['already_checked_in'] ?? false;
          _todayStatus = res['data']['today_status'];
          _userData = res['data']['user'];
          _qrPayload = res['data']['qr_payload'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = res['message'];
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Connection error: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _changeProfilePhoto() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    setState(() => _isLoading = true);
    try {
      final res = await ApiService.updateProfile(imagePath: image.path);
      if (res['status'] == 200) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Foto profil diperbarui!'), backgroundColor: Colors.green));
        _fetchHistory();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? 'Gagal update'), backgroundColor: Colors.red));
        setState(() => _isLoading = false);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      setState(() => _isLoading = false);
    }
  }

  void _showEditProfileDialog() {
    final Map<String, TextEditingController> controllers = {
      'alamat': TextEditingController(text: _userData?['alamat']),
      'tempat_lahir': TextEditingController(text: _userData?['tempat_lahir']),
      'tanggal_lahir': TextEditingController(text: _userData?['tanggal_lahir']),
      'pendidikan_terakhir': TextEditingController(text: _userData?['pendidikan_terakhir']),
      'tahun_mulai_bekerja': TextEditingController(text: _userData?['tahun_mulai_bekerja']?.toString()),
      'email': TextEditingController(text: _userData?['email']),
    };

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF1a1f36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Edit Profile', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Container(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: controllers.entries.map((e) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: TextField(
                    controller: e.value,
                    style: TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: e.key.replaceAll('_', ' ').toUpperCase(),
                      labelStyle: TextStyle(color: Colors.white38, fontSize: 10),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.blueAccent)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('BATAL', style: TextStyle(color: Colors.white38))),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isLoading = true);
              Map<String, String> data = {};
              controllers.forEach((key, controller) => data[key] = controller.text);
              
              final res = await ApiService.updateProfile(data: data);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(res['message']), backgroundColor: res['status'] == 200 ? Colors.green : Colors.red)
              );
              _fetchHistory();
            },
            child: Text('SIMPAN', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showResetPasswordDialog() {
    final TextEditingController _passController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF1a1f36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Reset Password', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: _passController,
          obscureText: true,
          style: TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'Password Baru',
            labelStyle: TextStyle(color: Colors.white60),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('BATAL', style: TextStyle(color: Colors.white38))),
          TextButton(
            onPressed: () async {
              if (_passController.text.isEmpty) return;
              Navigator.pop(context);
              setState(() => _isLoading = true);
              final res = await ApiService.resetPassword(_passController.text);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(res['message']), backgroundColor: res['status'] == 200 ? Colors.green : Colors.red)
              );
              _fetchHistory();
            },
            child: Text('RESET', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _submitAbsen(String status) async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.submitAbsensi(status);
      if (res['status'] == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Absensi berhasil dicatat!'), backgroundColor: Colors.green),
        );
        _fetchHistory();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Gagal mencatat absensi'), backgroundColor: Colors.red),
        );
        setState(() => _isLoading = false);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
      setState(() => _isLoading = false);
    }
  }

  void _showAbsenDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF1a1f36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Absensi Hari Ini', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Container(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _absenOption('Hadir', Colors.greenAccent, Icons.check_circle_outline),
              _absenOption('Izin', Colors.orangeAccent, Icons.info_outline),
              _absenOption('Sakit', Colors.redAccent, Icons.healing_outlined),
            ],
          ),
        ),
      ),
    );
  }

  Widget _absenOption(String status, Color color, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(status, style: TextStyle(color: Colors.white)),
      onTap: () {
        Navigator.pop(context);
        _submitAbsen(status);
      },
    );
  }

  void _showQrModal() {
    if (_qrPayload == null || _qrPayload!.isEmpty) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        content: Container(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('QR ABSENSI', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(20)),
                child: QrImageView(
                  data: _qrPayload!,
                  version: QrVersions.auto,
                  size: 200.0,
                ),
              ),
              SizedBox(height: 16),
              Text('Scan untuk melakukan absensi', style: TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String todayDate = "${DateTime.now().day.toString().padLeft(2, '0')}/${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year}";

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            IconButton(
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(),
              icon: Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            SizedBox(width: 4),
            Text('Absensi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w300)),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
            child: _isLoading && _userData == null
              ? Center(child: CircularProgressIndicator(color: Colors.white))
              : RefreshIndicator(
                  onRefresh: _fetchHistory,
                  color: Colors.blueAccent,
                  child: SingleChildScrollView(
                    physics: AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        // Profile Section (from Web)
                        GlassContainer(
                          width: double.infinity,
                          padding: EdgeInsets.all(20),
                          borderRadius: 24,
                          child: Column(
                            children: [
                              GestureDetector(
                                onTap: _changeProfilePhoto,
                                child: Stack(
                                  children: [
                                    Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        color: Colors.white10,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: Colors.white24),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(20),
                                        child: _userData?['profile'] != null
                                          ? Image.network(
                                              '${ApiService.baseUrl}/profile-photo/${_userData!['profile']}',
                                              fit: BoxFit.cover,
                                              headers: {'X-User-Id': _userData!['id'].toString()},
                                              errorBuilder: (context, error, stackTrace) => Icon(Icons.person, color: Colors.white38, size: 40),
                                            )
                                          : Icon(Icons.person, color: Colors.white38, size: 40),
                                      ),
                                    ),
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Container(
                                        padding: EdgeInsets.all(4),
                                        decoration: BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
                                        child: Icon(Icons.camera_alt, color: Colors.white, size: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 12),
                              Text(_userData?['username']?.toUpperCase() ?? '-', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                              Text('EMPLOYEE ECOSYSTEM', style: TextStyle(color: Colors.white38, fontSize: 10, letterSpacing: 1.2)),
                              SizedBox(height: 16),
                              Column(
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    height: 36,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.black,
                                        padding: EdgeInsets.symmetric(horizontal: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: _showEditProfileDialog,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.edit_note, size: 14),
                                          SizedBox(width: 6),
                                          Text('EDIT PROFILE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 36,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blueAccent,
                                        foregroundColor: Colors.white,
                                        padding: EdgeInsets.symmetric(horizontal: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: _showQrModal,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.qr_code_scanner, size: 14),
                                          SizedBox(width: 6),
                                          Text('GENERATE QR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 36,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.redAccent.withOpacity(0.2),
                                        foregroundColor: Colors.redAccent,
                                        padding: EdgeInsets.symmetric(horizontal: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: Colors.redAccent.withOpacity(0.3))),
                                      ),
                                      onPressed: _showResetPasswordDialog,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.lock_reset, size: 14),
                                          SizedBox(width: 6),
                                          Text('RESET PASSWORD', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 16),
  
                        // Absen Now / Today Status
                        GlassContainer(
                          padding: EdgeInsets.all(20),
                          borderRadius: 24,
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('STATUS HARI INI', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold)),
                                  Text(todayDate, style: TextStyle(color: Colors.white38, fontSize: 10)),
                                ],
                              ),
                              SizedBox(height: 16),
                              if (_alreadyCheckedIn)
                                Row(
                                  children: [
                                    Icon(Icons.check_circle, color: Colors.greenAccent, size: 32),
                                    SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('SUDAH ABSEN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                        Text('Status: ${_todayStatus?.toUpperCase()}', style: TextStyle(color: Colors.white38, fontSize: 11)),
                                      ],
                                    )
                                  ],
                                )
                              else
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white.withOpacity(0.1),
                                    foregroundColor: Colors.white,
                                    minimumSize: Size(double.infinity, 50),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.white24)),
                                  ),
                                  onPressed: _showAbsenDialog,
                                  child: Text('ABSEN SEKARANG', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(height: 16),
  
                        // Biodata Card (from Web)
                        GlassContainer(
                          padding: EdgeInsets.all(20),
                          borderRadius: 24,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('BIODATA', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              SizedBox(height: 16),
                              _buildBiodataRow('Alamat', _userData?['alamat']),
                              _buildBiodataRow('Pendidikan', _userData?['pendidikan_terakhir']),
                              _buildBiodataRow('TTL', '${_userData?['tempat_lahir'] ?? '-'}, ${_userData?['tanggal_lahir'] ?? '-'}'),
                              _buildBiodataRow('Mulai Kerja', _userData?['tahun_mulai_bekerja']?.toString()),
                              _buildBiodataRow('Email', _userData?['email']),
                            ],
                          ),
                        ),
                        SizedBox(height: 16),
                        
                        // History List
                        GlassContainer(
                          padding: EdgeInsets.all(20),
                          borderRadius: 24,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('HISTORI KEHADIRAN', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(child: Text('TANGGAL', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold))),
                                  Text('STATUS', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              Divider(color: Colors.white12, height: 24),
                              if (_history.isEmpty)
                                Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Belum ada riwayat', style: TextStyle(color: Colors.white24))))
                              else
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: NeverScrollableScrollPhysics(),
                                  itemCount: _history.length,
                                  itemBuilder: (context, index) {
                                    final item = _history[index];
                                    final status = item['status']?.toString().toLowerCase();
                                    Color statusColor = Colors.greenAccent;
                                    if (status == 'sakit') statusColor = Colors.orangeAccent;
                                    if (status == 'alfa' || status == 'izin') statusColor = Colors.redAccent;
  
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                                      child: Row(
                                        children: [
                                          Expanded(child: Text(item['tanggal'] ?? '-', style: TextStyle(color: Colors.white70, fontSize: 12))),
                                          Container(
                                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: statusColor.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(6),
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
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  Widget _buildBiodataRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.white38, fontSize: 12)),
          Flexible(
            child: Text(
              value ?? '-', 
              textAlign: TextAlign.right,
              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
