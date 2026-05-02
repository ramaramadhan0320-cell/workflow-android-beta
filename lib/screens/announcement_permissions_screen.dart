import 'package:flutter/material.dart';
import '../api_service.dart';
import '../widgets/glass_container.dart';

class AnnouncementPermissionsScreen extends StatefulWidget {
  @override
  _AnnouncementPermissionsScreenState createState() => _AnnouncementPermissionsScreenState();
}

class _AnnouncementPermissionsScreenState extends State<AnnouncementPermissionsScreen> {
  List<dynamic> _users = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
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
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Gagal memuat daftar user';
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

  Future<void> _togglePermission(int userId, int index) async {
    // Check current state based on string conversion for safety
    final bool currentVal = _users[index]['can_announce']?.toString() == '1';
    
    setState(() {
      _users[index]['can_announce'] = currentVal ? 0 : 1;
    });

    final response = await ApiService.toggleAnnouncementPermission(userId);
    
    if (response['status'] != 200 || response['success'] != true) {
      // Revert on failure
      setState(() {
        _users[index]['can_announce'] = currentVal ? 1 : 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(response['message'] ?? 'Gagal mengubah izin'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Akses Izin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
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
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: GlassContainer(
              width: double.infinity,
              borderRadius: 32,
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AKSES PENGUMUMAN', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('Atur izin publikasi user', style: TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 1.2)),
                        ],
                      ),
                      Icon(Icons.shield_outlined, color: Colors.white24, size: 32),
                    ],
                  ),
                  SizedBox(height: 24),
                  Expanded(
                    child: _isLoading
                        ? Center(child: CircularProgressIndicator(color: Colors.blueAccent))
                        : RefreshIndicator(
                            onRefresh: _fetchUsers,
                            color: Colors.blueAccent,
                            backgroundColor: Colors.white,
                            child: _error != null
                                ? ListView(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    children: [
                                      SizedBox(
                                        height: MediaQuery.of(context).size.height * 0.5,
                                        child: Center(
                                          child: Padding(
                                            padding: const EdgeInsets.all(40),
                                            child: Text(
                                              _error!,
                                              style: const TextStyle(color: Colors.redAccent),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : _users.isEmpty
                                    ? ListView(
                                        physics: const AlwaysScrollableScrollPhysics(),
                                        children: [
                                          SizedBox(
                                            height: MediaQuery.of(context).size.height * 0.5,
                                            child: const Center(
                                              child: Text(
                                                'Belum ada data user',
                                                style: TextStyle(color: Colors.white70),
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : ListView.builder(
                                        padding: const EdgeInsets.only(top: 8),
                                        physics: const AlwaysScrollableScrollPhysics(),
                                        itemCount: _users.length,
                                        itemBuilder: (context, index) {
                                          final u = _users[index];
                                          final isAdmin = u['role'].toString().toLowerCase() == 'admin';
                                          final isGranted = u['can_announce']?.toString() == '1';
                                          final hasProfile = u['profile'] != null && u['profile'].toString().isNotEmpty;

                                          return Container(
                                            margin: const EdgeInsets.only(bottom: 12),
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withOpacity(0.05),
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(color: Colors.white10),
                                            ),
                                            child: Row(
                                              children: [
                                                CircleAvatar(
                                                  radius: 18,
                                                  backgroundColor: Colors.blueAccent.withOpacity(0.2),
                                                  backgroundImage: hasProfile 
                                                    ? NetworkImage('${ApiService.baseUrl}/profile-photo/${u['profile']}')
                                                    : null,
                                                  child: !hasProfile ? Text(
                                                    u['username']?.isNotEmpty == true ? u['username'][0].toUpperCase() : '?',
                                                    style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 14),
                                                  ) : null,
                                                ),
                                                const SizedBox(width: 16),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(u['username'] ?? '-', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                                                      Text(u['role']?.toString().toUpperCase() ?? '-', style: const TextStyle(color: Colors.white30, fontSize: 9, letterSpacing: 1.1)),
                                                    ],
                                                  ),
                                                ),
                                                if (isAdmin)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: Colors.blueAccent.withOpacity(0.1),
                                                      borderRadius: BorderRadius.circular(12),
                                                      border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
                                                    ),
                                                    child: const Text('FULL ACCESS', style: TextStyle(color: Colors.blueAccent, fontSize: 8, fontWeight: FontWeight.bold)),
                                                  )
                                                else
                                                  GestureDetector(
                                                    onTap: () => _togglePermission(int.parse(u['id'].toString()), index),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                      decoration: BoxDecoration(
                                                        color: isGranted ? Colors.green.withOpacity(0.2) : Colors.white.withOpacity(0.05),
                                                        borderRadius: BorderRadius.circular(12),
                                                        border: Border.all(color: isGranted ? Colors.green.withOpacity(0.5) : Colors.white10),
                                                        boxShadow: isGranted ? [BoxShadow(color: Colors.green.withOpacity(0.1), blurRadius: 8, spreadRadius: 1)] : [],
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                            isGranted ? Icons.check_circle : Icons.circle_outlined,
                                                            color: isGranted ? Colors.greenAccent : Colors.white38,
                                                            size: 14,
                                                          ),
                                                          const SizedBox(width: 6),
                                                          Text(
                                                            isGranted ? 'DIBERIKAN' : 'BERI IZIN',
                                                            style: TextStyle(
                                                              color: isGranted ? Colors.white : Colors.white38,
                                                              fontSize: 9,
                                                              fontWeight: FontWeight.bold,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
