import 'package:flutter/material.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api_service.dart';
import 'login_screen.dart';
import '../widgets/glass_container.dart';
import 'placeholder_screen.dart';
import 'task_screen.dart';
import 'absensi_screen.dart';
import 'payment_screen.dart';
import 'report_screen.dart';
import 'roles_screen.dart';
import 'announcement_screen.dart';
import 'bank_file_screen.dart';
import 'management_payment_screen.dart';
import 'integration_screen.dart';
import 'credit_screen.dart';
import '../widgets/app_drawer.dart';

class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  Map<String, dynamic>? _summaryData;
  List<dynamic> _tasks = [];
  bool _isLoading = true;
  String? _error;
  String _currentTime = "";
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchDashboard();
    _currentTime = DateFormat('HH:mm:ss').format(DateTime.now());

    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentTime = DateFormat('HH:mm:ss').format(DateTime.now());
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchDashboard() async {
    try {
      final summaryResponse = await ApiService.getDashboardSummary();
      final tasksResponse = await ApiService.getTasks();
      
      if (summaryResponse['status'] == 200 && tasksResponse['status'] == 200) {
        setState(() {
          _summaryData = summaryResponse['data'];
          _tasks = tasksResponse['data'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = summaryResponse['message'] ?? tasksResponse['message'] ?? 'Failed to load data';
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

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }



  Widget _buildShortcutCard(BuildContext context, IconData icon, String title, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: GlassContainer(
          height: 100,
          padding: EdgeInsets.all(8),
          borderRadius: 16,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 32),
              SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
              )
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return Colors.yellow;
      case 'PAYMENT PENDING':
        return Colors.redAccent;
      case 'PROCESS':
        return Colors.orange;
      case 'FINISHING':
        return Colors.greenAccent;
      case 'DONE':
        return Colors.lightBlueAccent;
      default:
        return Colors.white70;
    }
  }

  Widget _buildStatusWidget(String status) {
    final color = _getStatusColor(status);
    
    if (status.toUpperCase() == 'PAYMENT PENDING') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('PAYMENT', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold, height: 1.0)),
          Text('PENDING', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold, height: 1.0)),
        ],
      );
    }
    
    return Text(
      status, 
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      overflow: TextOverflow.ellipsis,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: Colors.blueAccent)),
      );
    }

    String todayDate = "${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}";

    return Scaffold(
      key: _scaffoldKey,
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.menu, color: Colors.white),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      drawer: AppDrawer(currentRoute: 'dashboard'),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _fetchDashboard,
            color: Colors.blueAccent,
            backgroundColor: Colors.white,
            child: CustomScrollView(
              physics: AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(16.0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Dashboard', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w300)),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(todayDate, style: TextStyle(color: Colors.white70, fontSize: 12)),
                                Text(_currentTime, style: TextStyle(color: Colors.blueAccent, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 0.0),
                    child: Column(
                      children: [
                        // Task List Card - Expanding to fill space
                        Expanded(
                          child: GlassContainer(
                            padding: EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Task List', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                    GestureDetector(
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (context) => TaskScreen()),
                                        ).then((_) => _fetchDashboard());
                                      },
                                      child: Container(
                                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          children: [
                                            Text('DETAIL', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                            Icon(Icons.arrow_forward_ios, color: Colors.white, size: 10),
                                          ],
                                        ),
                                      ),
                                    )
                                  ],
                                ),
                                SizedBox(height: 20),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(child: Text('TASK', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold))),
                                    Expanded(child: Text('CONSUMER', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold))),
                                    Expanded(child: Text('STATUS', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold))),
                                    Text('DATE', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                Divider(color: Colors.white24, height: 20),
                                // Replaced ListView with Column to prevent RenderViewport intrinsic dimension error
                                // inside SliverFillRemaining/Expanded context.
                                Column(
                                  children: _tasks.isEmpty 
                                    ? [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 20),
                                          child: Center(child: Text('No tasks available', style: TextStyle(color: Colors.white70))),
                                        )
                                      ]
                                    : _tasks.map((task) {
                                        String dateEntry = task['date_entry'] ?? '-';
                                        if (dateEntry.length >= 10 && dateEntry.contains('-')) {
                                          List<String> parts = dateEntry.substring(0, 10).split('-');
                                          if (parts.length == 3) {
                                            String year = parts[0].length == 4 ? parts[0].substring(2) : parts[0];
                                            dateEntry = '${parts[2]}.${parts[1]}.$year';
                                          }
                                        }
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(child: Text(task['task_name'] ?? '-', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
                                              Expanded(child: Text(task['consumer'] ?? '-', style: TextStyle(color: Colors.white70, fontSize: 11), overflow: TextOverflow.ellipsis)),
                                              Expanded(child: _buildStatusWidget((task['status'] ?? 'PROCESS').toString())),
                                              Text(dateEntry, style: TextStyle(color: Colors.white70, fontSize: 10)),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ),
                        
                        
                        SizedBox(height: 16),
                        
                        // Shortcut Buttons
                        Row(
                          children: [
                            _buildShortcutCard(context, Icons.person_outline, 'ABSENSI', () {
                              Navigator.push(context, MaterialPageRoute(builder: (context) => AbsensiScreen()));
                            }),
                            SizedBox(width: 12),
                            _buildShortcutCard(context, Icons.money, 'PAYMENT', () {
                              Navigator.push(context, MaterialPageRoute(builder: (context) => PaymentScreen()));
                            }),
                            SizedBox(width: 12),
                            _buildShortcutCard(context, Icons.description_outlined, 'REPORT', () {
                              Navigator.push(context, MaterialPageRoute(builder: (context) => ReportScreen()));
                            }),
                          ],
                        ),
                        SizedBox(height: 16), // Bottom padding
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
