import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api_service.dart';
import '../widgets/glass_container.dart';
import 'package:intl/intl.dart';
import '../widgets/app_drawer.dart';

class RolesScreen extends StatefulWidget {
  @override
  _RolesScreenState createState() => _RolesScreenState();
}

class _RolesScreenState extends State<RolesScreen> {
  List<dynamic> _users = [];
  bool _isLoading = true;
  String? _error;
  int? _currentUserId;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _fetchRoles();
  }

  Future<void> _fetchRoles() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ApiService.getRoles();
      if (!mounted) return;
      
      if (response['status'] == 200) {
        setState(() {
          _users = response['data'] ?? [];
          _currentUserId = int.tryParse(response['current_user_id']?.toString() ?? '');
          _isLoading = false;
        });
      } else if (response['status'] == 403 || response['status'] == 401) {
        setState(() {
          _error = 'Akses Ditolak. Hanya admin yang dapat mengakses halaman ini.';
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Gagal memuat data roles';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Koneksi error: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _showUserBottomSheet({Map<String, dynamic>? user}) {
    final isEditing = user != null;
    final usernameController = TextEditingController(text: isEditing ? user['username'] : '');
    final passwordController = TextEditingController();
    final gajiController = TextEditingController(text: isEditing ? (user['gaji_total']?.toString() ?? '') : '');
    bool canAnnounce = isEditing ? (user['can_announce']?.toString() == '1') : false;
    
    String selectedRole = 'user';
    if (isEditing && user['role'] != null) {
      String rawRole = user['role'].toString().trim().toLowerCase();
      if (['admin', 'karyawan', 'user'].contains(rawRole)) {
        selectedRole = rawRole;
      }
    } else {
      selectedRole = 'karyawan';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: Color(0xFF1a264a),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border.all(color: Colors.white24),
                ),
                padding: EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditing ? 'EDIT USER' : 'TAMBAH USER',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                      ),
                      SizedBox(height: 24),
                      _buildFormLabel('USERNAME'),
                      _buildTextField(usernameController, 'Masukkan username', Icons.person),
                      SizedBox(height: 16),
                      _buildFormLabel(isEditing ? 'PASSWORD (OPSIONAL)' : 'PASSWORD'),
                      _buildTextField(
                        passwordController, 
                        isEditing ? 'Kosongkan jika tidak diubah' : 'Masukkan password', 
                        Icons.lock, 
                        obscureText: true
                      ),
                      SizedBox(height: 16),
                      _buildFormLabel('ROLE'),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: selectedRole,
                            isExpanded: true,
                            dropdownColor: Color(0xFF1a264a),
                            style: TextStyle(color: Colors.white),
                            items: [
                              DropdownMenuItem(value: 'admin', child: Text('Admin')),
                              DropdownMenuItem(value: 'karyawan', child: Text('Karyawan')),
                              DropdownMenuItem(value: 'user', child: Text('User')),
                            ],
                            onChanged: (val) {
                              if (val != null) setModalState(() => selectedRole = val);
                            },
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildFormLabel('GAJI TOTAL'),
                      _buildTextField(gajiController, 'Contoh: 5000000', Icons.attach_money, isNumber: true),
                      SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Bisa Membuat Pengumuman', style: TextStyle(color: Colors.white, fontSize: 14)),
                          Switch(
                            value: canAnnounce,
                            onChanged: (val) => setModalState(() => canAnnounce = val),
                            activeColor: Colors.blueAccent,
                          ),
                        ],
                      ),
                      SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent,
                            padding: EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () async {
                            final username = usernameController.text.trim();
                            final password = passwordController.text;
                            final gaji = gajiController.text.trim();

                            if (username.isEmpty || gaji.isEmpty || (!isEditing && password.isEmpty)) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Harap lengkapi semua field yang wajib')));
                              return;
                            }

                            Navigator.pop(modalContext);
                            setState(() => _isLoading = true);

                            final data = {
                              'username': username,
                              'role': selectedRole,
                              'gaji_total': gaji.replaceAll('.', ''),
                              'can_announce': canAnnounce ? 1 : 0,
                            };

                            if (password.isNotEmpty) {
                              data['password'] = password;
                            }

                            Map<String, dynamic> response;
                            if (isEditing) {
                              response = await ApiService.updateRole(int.parse(user['id'].toString()), data);
                            } else {
                              response = await ApiService.addRole(data);
                            }

                            if (response['status'] == 200) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(response['message'] ?? 'Berhasil disimpan'),
                                  backgroundColor: Colors.green,
                                ));
                              }
                              await _fetchRoles();
                            } else {
                              if (mounted) {
                                setState(() => _isLoading = false);
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(response['message'] ?? 'Gagal menyimpan'),
                                  backgroundColor: Colors.red,
                                ));
                              }
                            }
                          },
                          child: Text('Simpan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDelete(dynamic user) {
    if (user['id'].toString() == _currentUserId?.toString()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Anda tidak dapat menghapus akun Anda sendiri'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Color(0xFF1a264a),
        title: Text('Konfirmasi', style: TextStyle(color: Colors.white)),
        content: Text('Apakah Anda yakin ingin menghapus user ${user['username']}?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Batal', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(dialogContext);
              setState(() => _isLoading = true);
              final response = await ApiService.deleteRole(int.parse(user['id'].toString()));
              if (response['status'] == 200) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('User berhasil dihapus'), backgroundColor: Colors.green));
                _fetchRoles();
              } else {
                setState(() => _isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response['message'] ?? 'Gagal menghapus'), backgroundColor: Colors.red));
              }
            },
            child: Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildFormLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        label,
        style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.0),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, IconData icon, {bool obscureText = false, bool isNumber = false}) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white24, fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.white54, size: 20),
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blueAccent)),
      ),
    );
  }

  Color _getRoleColor(String role) {
    String r = role.trim().toLowerCase();
    if (r == 'admin') return Colors.redAccent;
    if (r == 'karyawan') return Colors.blueAccent;
    return Colors.greenAccent;
  }

  @override
  Widget build(BuildContext context) {
    final NumberFormat currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      key: _scaffoldKey,
      drawer: AppDrawer(currentRoute: 'roles'),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.menu, color: Colors.white),
                          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                        ),
                        Text('Manajemen Roles', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w300)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 100.0),
                      child: GlassContainer(
                        width: double.infinity,
                        padding: EdgeInsets.all(16),
                        borderRadius: 24,
                        child: _isLoading
                            ? Center(child: CircularProgressIndicator(color: Colors.blueAccent))
                            : _error != null
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24.0),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.lock_outline, color: Colors.redAccent, size: 48),
                                          SizedBox(height: 16),
                                          Text(_error!, style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                                        ],
                                      ),
                                    ),
                                  )
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text('Daftar Users', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                          Text('${_users.length} Users', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                        ],
                                      ),
                                      SizedBox(height: 16),
                                      Expanded(
                                        child: RefreshIndicator(
                                          onRefresh: _fetchRoles,
                                          color: Colors.blueAccent,
                                          backgroundColor: Color(0xFF1a264a),
                                          child: ListView.builder(
                                            physics: AlwaysScrollableScrollPhysics(),
                                            itemCount: _users.length,
                                            itemBuilder: (context, index) {
                                              final u = _users[index];
                                              final isCurrentUser = u['id'].toString() == _currentUserId?.toString();

                                              return Container(
                                                margin: EdgeInsets.only(bottom: 12),
                                                padding: EdgeInsets.all(16),
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withOpacity(0.05),
                                                  borderRadius: BorderRadius.circular(16),
                                                  border: Border.all(color: Colors.white10),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Container(
                                                      width: 42,
                                                      height: 42,
                                                      decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: _getRoleColor(u['role'] ?? '').withOpacity(0.15),
                                                        border: Border.all(color: _getRoleColor(u['role'] ?? '').withOpacity(0.4), width: 1.5),
                                                      ),
                                                      child: ClipOval(
                                                        child: (u['profile'] != null && u['profile'].toString().isNotEmpty)
                                                            ? Image.network(
                                                                '${ApiService.baseUrl}/profile-photo/${u['profile']}',
                                                                fit: BoxFit.cover,
                                                                errorBuilder: (context, error, stackTrace) => _buildInitial(u['username'] ?? 'U', _getRoleColor(u['role'] ?? '')),
                                                              )
                                                            : _buildInitial(u['username'] ?? 'U', _getRoleColor(u['role'] ?? '')),
                                                      ),
                                                    ),
                                                    SizedBox(width: 16),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Row(
                                                            children: [
                                                              Text(u['username'] ?? '-', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                                              if (isCurrentUser) ...[
                                                                SizedBox(width: 8),
                                                                Container(
                                                                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                                  decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                                                                  child: Text('YOU', style: TextStyle(color: Colors.greenAccent, fontSize: 8, fontWeight: FontWeight.bold)),
                                                                )
                                                              ]
                                                            ],
                                                          ),
                                                          SizedBox(height: 4),
                                                          Text(
                                                            currencyFormat.format(int.tryParse(u['gaji_total']?.toString() ?? '0') ?? 0),
                                                            style: TextStyle(color: Colors.white54, fontSize: 12),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    IconButton(
                                                      icon: Icon(Icons.edit_outlined, color: Colors.blueAccent, size: 20),
                                                      onPressed: () => _showUserBottomSheet(user: u),
                                                    ),
                                                    IconButton(
                                                      icon: Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                                      onPressed: () => _confirmDelete(u),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                      SizedBox(height: 16),
                                    ],
                                  ),
                      ),
                    ),
                  ),
                ],
              ),
              if (!_isLoading && _error == null)
                Positioned(
                  bottom: 24,
                  left: 24,
                  right: 24,
                  child: GestureDetector(
                    onTap: () => _showUserBottomSheet(),
                    child: GlassContainer(
                      width: double.infinity,
                      height: 60,
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      borderRadius: 16,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_add_alt_1, color: Colors.white, size: 20),
                          SizedBox(width: 12),
                          Text('TAMBAH USER BARU',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2)),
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

  Widget _buildInitial(String name, Color color) {
    String initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    return Center(
      child: Text(
        initial,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18),
      ),
    );
  }
}
