import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../api_service.dart';
import '../widgets/glass_container.dart';
import '../widgets/app_drawer.dart';
import 'announcement_permissions_screen.dart';

class AnnouncementScreen extends StatefulWidget {
  @override
  _AnnouncementScreenState createState() => _AnnouncementScreenState();
}

class _AnnouncementScreenState extends State<AnnouncementScreen> {
  List<dynamic> _announcements = [];
  bool _isLoading = true;
  String? _error;
  bool _canCreate = false;
  bool _isAdmin = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _fetchAnnouncements();
  }

  Future<void> _fetchAnnouncements() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ApiService.getAnnouncements();
      if (!mounted) return;

      if (response['status'] == 200) {
        setState(() {
          _announcements = response['data'] ?? [];
          _canCreate = response['can_create'] ?? false;
          _isAdmin = response['is_admin'] ?? false;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Gagal memuat pengumuman';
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

  void _showAddDialog() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: Color(0xFF1a264a),
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: Colors.white24),
          ),
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('BUAT PENGUMUMAN', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              SizedBox(height: 24),
              _buildFieldLabel('JUDUL'),
              _buildTextField(titleController, 'Judul pengumuman', Icons.title),
              SizedBox(height: 16),
              _buildFieldLabel('KONTEN'),
              _buildTextField(contentController, 'Isi pengumuman...', Icons.notes, maxLines: 4),
              SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () async {
                    if (titleController.text.isEmpty || contentController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Harap isi judul dan konten')));
                      return;
                    }

                    Navigator.pop(modalContext);
                    setState(() => _isLoading = true);

                    final response = await ApiService.addAnnouncement({
                      'title': titleController.text,
                      'content': contentController.text,
                    });

                    if (response['status'] == 200) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response['message']), backgroundColor: Colors.green));
                      _fetchAnnouncements();
                    } else {
                      setState(() => _isLoading = false);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response['message']), backgroundColor: Colors.red));
                    }
                  },
                  child: Text('PUBLIKASIKAN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                ),
              ),
              SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4),
      child: Text(label, style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.0)),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, IconData icon, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white24),
        prefixIcon: Icon(icon, color: Colors.white54, size: 20),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.blueAccent)),
      ),
    );
  }

  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Color(0xFF1a264a),
        title: Text('Hapus Pengumuman?', style: TextStyle(color: Colors.white)),
        content: Text('Tindakan ini tidak dapat dibatalkan.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('BATAL', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              final res = await ApiService.deleteAnnouncement(id);
              if (res['status'] == 200) {
                _fetchAnnouncements();
              } else {
                setState(() => _isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message']), backgroundColor: Colors.red));
              }
            },
            child: Text('HAPUS', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _handleApproval(int id, bool approve) async {
    setState(() => _isLoading = true);
    final res = approve ? await ApiService.approveAnnouncement(id) : await ApiService.rejectAnnouncement(id);
    if (res['status'] == 200) {
      _fetchAnnouncements();
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message']), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: AppDrawer(currentRoute: 'announcement'),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(image: AssetImage('assets/images/bg.jpg'), fit: BoxFit.cover),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: GlassContainer(
                    width: double.infinity,
                    borderRadius: 32,
                    padding: EdgeInsets.all(16),
                    child: _isLoading
                        ? Center(child: CircularProgressIndicator(color: Colors.blueAccent))
                        : _error != null
                            ? Center(child: Text(_error!, style: TextStyle(color: Colors.redAccent)))
                            : _announcements.isEmpty
                                ? Center(child: Text('Tidak ada pengumuman', style: TextStyle(color: Colors.white54)))
                                : RefreshIndicator(
                                    onRefresh: _fetchAnnouncements,
                                    child: ListView.builder(
                                      itemCount: _announcements.length,
                                      itemBuilder: (context, index) => _buildAnnouncementCard(_announcements[index]),
                                    ),
                                  ),
                  ),
                ),
              ),
              SizedBox(height: 24),
            ],
          ),
        ),
      ),
      floatingActionButton: _canCreate && !_isLoading
          ? FloatingActionButton(
              onPressed: _showAddDialog,
              backgroundColor: Colors.blueAccent,
              child: Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.menu, color: Colors.white),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PENGUMUMAN', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
              Text('Informasi & Update Terbaru', style: TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
          Spacer(),
          if (_isAdmin)
            IconButton(
              icon: Icon(Icons.admin_panel_settings_outlined, color: Colors.blueAccent),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => AnnouncementPermissionsScreen()),
              ),
              tooltip: 'Akses Izin',
            ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementCard(dynamic item) {
    final dateStr = item['created_at'] != null ? DateFormat('dd MMM yyyy, HH:mm').format(DateTime.parse(item['created_at'])) : '-';
    final status = (item['status'] ?? '').toString().toLowerCase();
    final isPending = status == 'pending';
    final bool canDelete = _isAdmin;

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item['title'] ?? 'Tanpa Judul',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              if (canDelete)
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Colors.white54, size: 20),
                  color: Color(0xFF1a264a),
                  onSelected: (val) {
                    if (val == 'delete') _confirmDelete(int.parse(item['id'].toString()));
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(value: 'delete', child: Text('Hapus', style: TextStyle(color: Colors.redAccent))),
                  ],
                ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            children: [
              _buildAuthorAvatar(item),
              SizedBox(width: 8),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item['username'] ?? 'User',
                  style: TextStyle(color: Colors.blueAccent, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              SizedBox(width: 8),
              Text(dateStr, style: TextStyle(color: Colors.white30, fontSize: 10)),
              Spacer(),
              _buildStatusBadge(item['status']),
            ],
          ),
          Divider(color: Colors.white10, height: 24),
          Text(
            item['content'] ?? '',
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
          ),
          if (_isAdmin && isPending) ...[
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _handleApproval(int.parse(item['id'].toString()), false),
                    child: Text('TOLAK', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _handleApproval(int.parse(item['id'].toString()), true),
                    child: Text('SETUJUI', style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAuthorAvatar(dynamic item) {
    final username = item['username'] ?? 'U';
    final profile = item['profile'];
    final color = Colors.blueAccent;

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white10, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: profile != null && profile.isNotEmpty
            ? Image.network(
                '${ApiService.baseUrl}/profile-photo/$profile',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _buildInitialAvatar(username, color),
              )
            : _buildInitialAvatar(username, color),
      ),
    );
  }

  Widget _buildInitialAvatar(String name, Color color) {
    return Container(
      color: color.withOpacity(0.2),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildStatusBadge(String? status) {
    String s = (status ?? '').toLowerCase();
    Color color = Colors.green;
    String label = 'PUBLISHED';

    if (s == 'pending') {
      color = Colors.orange;
      label = 'PENDING';
    } else if (s == 'rejected') {
      color = Colors.redAccent;
      label = 'REJECTED';
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.bold)),
    );
  }
}
