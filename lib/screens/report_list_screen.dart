import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../widgets/glass_container.dart';
import 'csv_viewer_screen.dart';

class ReportListScreen extends StatefulWidget {
  @override
  _ReportListScreenState createState() => _ReportListScreenState();
}

class _ReportListScreenState extends State<ReportListScreen> {
  List<File> _reports = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {

      final appDir = await getExternalStorageDirectory();
      List<File> files = [];
      
      if (appDir != null && await appDir.exists()) {
        files.addAll(appDir.listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.csv') || f.path.endsWith('.xls'))
          .toList());
      }

      // Sort by last modified (newest first)
      files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      
      setState(() => _reports = files);
    } catch (e) {
      debugPrint('Error loading reports: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _shareFile(File file) async {
    final fileName = file.path.split('/').last;
    await Share.shareXFiles([XFile(file.path)], text: 'Laporan Harian: $fileName');
  }

  Future<void> _deleteFile(File file) async {
    try {
      await file.delete();
      _loadReports();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Laporan berhasil dihapus')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus file'), backgroundColor: Colors.redAccent));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
      );
    }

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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      'Riwayat Unduhan',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    Spacer(),
                  ],
                ),
              ),


              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadReports,
                  color: Colors.blueAccent,
                  backgroundColor: Colors.white,
                  child: _reports.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(

                          physics: AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.all(16),
                          itemCount: _reports.length,
                          itemBuilder: (context, index) {
                            final file = _reports[index];
                            final fileName = file.path.split('/').last;
                            final stats = file.statSync();
                            final size = (stats.size / 1024).toStringAsFixed(1);
                            final dateStr = DateFormat('dd MMM yyyy, HH:mm').format(stats.modified);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GlassContainer(
                                padding: EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: Colors.greenAccent.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(Icons.description, color: Colors.greenAccent, size: 24),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            fileName,
                                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            '$dateStr • $size KB',
                                            style: TextStyle(color: Colors.white38, fontSize: 10),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [

                                        _buildActionButton(
                                          icon: Icons.open_in_new,
                                          color: Colors.blueAccent,
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => CsvViewerScreen(
                                                  filePath: file.path,
                                                  title: fileName,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        _buildActionButton(
                                          icon: Icons.share,
                                          color: Colors.orangeAccent,
                                          onTap: () => _shareFile(file),
                                        ),
                                        _buildActionButton(
                                          icon: Icons.delete_outline,
                                          color: Colors.redAccent,
                                          onTap: () => _confirmDelete(file),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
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
    );
  }

  Widget _buildActionButton({required IconData icon, required Color color, required VoidCallback onTap}) {
    return IconButton(
      icon: Icon(icon, color: color, size: 20),
      onPressed: onTap,
      padding: EdgeInsets.symmetric(horizontal: 8),
      constraints: BoxConstraints(),
      splashRadius: 20,
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: AlwaysScrollableScrollPhysics(),
      children: [
        Container(
          height: 500,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.folder_open, color: Colors.white12, size: 80),
              SizedBox(height: 16),
              Text(
                'Belum ada laporan yang diunduh',
                style: TextStyle(color: Colors.white38, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'Tarik ke bawah untuk memuat ulang',
                style: TextStyle(color: Colors.white10, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _confirmDelete(File file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF1a264a),
        title: Text('Hapus File?', style: TextStyle(color: Colors.white)),
        content: Text('Apakah Anda yakin ingin menghapus laporan ini?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('BATAL')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteFile(file);
            },
            child: Text('HAPUS', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}
