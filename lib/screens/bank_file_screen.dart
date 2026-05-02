import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:http/http.dart' as http;
import '../api_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/glass_container.dart';

class BankFileScreen extends StatefulWidget {
  @override
  _BankFileScreenState createState() => _BankFileScreenState();
}

class _BankFileScreenState extends State<BankFileScreen> {
  List<dynamic> _files = [];
  bool _isLoading = true;
  bool _isUploading = false;
  double _uploadProgress = 0.0;
  String? _error;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _fetchFiles();
  }

  Future<void> _fetchFiles() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ApiService.getBankFiles();
      if (!mounted) return;

      if (response['status'] == 200) {
        setState(() {
          _files = response['data'] ?? [];
          _isAdmin = response['is_admin'] ?? false;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Gagal memuat file';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _pickAndUploadFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles();

      if (result != null) {
        File file = File(result.files.single.path!);
        
        setState(() { 
          _isUploading = true; 
          _uploadProgress = 0.0;
        });
        
        final response = await ApiService.uploadBankFile(
          file, 
          onProgress: (progress) {
            setState(() { _uploadProgress = progress; });
          }
        );
        
        setState(() { _isUploading = false; });

        if (response['status'] == 200) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('File berhasil diunggah'), backgroundColor: Colors.green));
          _fetchFiles();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response['message'] ?? 'Gagal unggah file'), backgroundColor: Colors.red));
        }
      }
    } catch (e) {
      setState(() { _isUploading = false; });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _downloadAndOpenFile(String filename) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Mengunduh file...'), duration: Duration(seconds: 1)));
      
      final url = '${ApiService.baseUrl}/bank-file/download/$filename';
      final response = await http.get(Uri.parse(url), headers: await ApiService.getHeaders());
      
      if (response.statusCode == 200) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/$filename');
        await file.writeAsBytes(response.bodyBytes);
        
        await OpenFilex.open(file.path);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal unduh file'), backgroundColor: Colors.red));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _confirmDelete(String filename) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus File?'),
        content: Text('Apakah Anda yakin ingin menghapus $filename?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Hapus', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() { _isLoading = true; });
      final response = await ApiService.deleteBankFile(filename);
      if (response['status'] == 200) {
        _fetchFiles();
      } else {
        setState(() { _isLoading = false; });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(response['message'] ?? 'Gagal hapus file'), backgroundColor: Colors.red));
      }
    }
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return "0 B";
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB";
    return "${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB";
  }

  Widget _getFileLeading(String filename) {
    String ext = filename.split('.').last.toLowerCase();
    bool isImage = ['png', 'jpg', 'jpeg'].contains(ext);

    if (isImage) {
      final url = '${ApiService.baseUrl}/bank-file/download/$filename';
      return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: Colors.white10,
        ),
        clipBehavior: Clip.antiAlias,
        child: FutureBuilder<Map<String, String>>(
          future: ApiService.getHeaders(),
          builder: (context, snapshot) {
            if (snapshot.hasData) {
              return Image.network(
                url,
                headers: snapshot.data,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Icon(Icons.image, color: Colors.blueAccent),
              );
            }
            return Center(child: SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white24)));
          },
        ),
      );
    }

    IconData iconData;
    Color iconColor;

    switch (ext) {
      case 'pdf': 
        iconData = Icons.picture_as_pdf;
        iconColor = Colors.redAccent;
        break;
      case 'xlsx':
      case 'xls':
      case 'csv': 
        iconData = Icons.table_chart;
        iconColor = Colors.greenAccent;
        break;
      case 'zip':
      case 'rar': 
        iconData = Icons.folder_zip;
        iconColor = Colors.orangeAccent;
        break;
      case 'ai':
      case 'cdr':
      case 'psd':
      case 'eps':
        iconData = Icons.design_services;
        iconColor = Colors.purpleAccent;
        break;
      default: 
        iconData = Icons.insert_drive_file;
        iconColor = Colors.blueAccent;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(iconData, color: iconColor, size: 24),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(currentRoute: 'bank_file'),
      extendBodyBehindAppBar: true,
      floatingActionButton: FloatingActionButton(
        onPressed: _pickAndUploadFile,
        backgroundColor: Colors.blueAccent,
        child: Icon(Icons.upload_file, color: Colors.white),
      ),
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
                  children: [
                    Builder(
                      builder: (context) => IconButton(
                        icon: Icon(Icons.menu, color: Colors.white),
                        onPressed: () => Scaffold.of(context).openDrawer(),
                      ),
                    ),
                    Text('Bank File', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w300)),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: GlassContainer(
                    width: double.infinity,
                    padding: EdgeInsets.all(16),
                    borderRadius: 24,
                    child: Column(
                      children: [
                        if (_isUploading)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Mengunggah...', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                    Text('${(_uploadProgress * 100).toStringAsFixed(0)}%', style: TextStyle(color: Colors.blueAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: _uploadProgress,
                                  backgroundColor: Colors.white10,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blueAccent),
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _fetchFiles,
                            backgroundColor: Colors.white,
                            color: Colors.blueAccent,
                            child: _isLoading && _files.isEmpty
                              ? ListView(children: [SizedBox(height: 200), Center(child: CircularProgressIndicator(color: Colors.white))])
                              : _error != null
                                ? ListView(children: [
                                    SizedBox(height: 150),
                                    Center(child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
                                        SizedBox(height: 16),
                                        Text(_error!, style: TextStyle(color: Colors.white70)),
                                        TextButton(onPressed: _fetchFiles, child: Text('Coba Lagi', style: TextStyle(color: Colors.blueAccent)))
                                      ],
                                    ))
                                  ])
                                : _files.isEmpty
                                  ? ListView(children: [
                                      SizedBox(height: 150),
                                      Center(child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.folder_open, color: Colors.white24, size: 64),
                                          SizedBox(height: 16),
                                          Text('Belum ada file', style: TextStyle(color: Colors.white54)),
                                        ],
                                      ))
                                    ])
                                  : ListView.builder(
                                      physics: AlwaysScrollableScrollPhysics(),
                                      itemCount: _files.length,
                                      itemBuilder: (context, index) {
                                        final f = _files[index];
                                        return Container(
                                          margin: EdgeInsets.only(bottom: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.05),
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                          child: ListTile(
                                            onTap: () => _downloadAndOpenFile(f['name']),
                                            leading: _getFileLeading(f['name']),
                                            title: Text(f['name'], style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
                                            subtitle: Text('${_formatSize(f['size'])} • ${f['modified_formatted']}', style: TextStyle(color: Colors.white38, fontSize: 11)),
                                            trailing: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  icon: Icon(Icons.download, color: Colors.white54, size: 20),
                                                  onPressed: () => _downloadAndOpenFile(f['name']),
                                                ),
                                                if (_isAdmin)
                                                  IconButton(
                                                    icon: Icon(Icons.delete_outline, color: Colors.redAccent.withOpacity(0.7), size: 20),
                                                    onPressed: () => _confirmDelete(f['name']),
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
              ),
              SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
