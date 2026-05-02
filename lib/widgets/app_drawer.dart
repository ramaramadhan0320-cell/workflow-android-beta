import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/login_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/roles_screen.dart';
import '../screens/announcement_screen.dart';
import '../screens/bank_file_screen.dart';
import '../screens/management_payment_screen.dart';
import '../screens/integration_screen.dart';
import '../screens/credit_screen.dart';
import '../widgets/glass_container.dart';

class AppDrawer extends StatelessWidget {
  final String currentRoute;

  AppDrawer({required this.currentRoute});

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => LoginScreen()),
      (route) => false,
    );
  }

  void _navigateTo(BuildContext context, Widget screen, String routeName) {
    Navigator.pop(context); // Close drawer
    if (currentRoute == routeName) return;
    
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: GlassContainer(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: BoxDecoration(color: Colors.transparent),
                  child: Center(
                    child: Image.asset(
                      'assets/images/Logo 3.png',
                      width: 80,
                      height: 80,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                _drawerItem(Icons.dashboard, 'Dashboard', currentRoute == 'dashboard', () {
                  _navigateTo(context, DashboardScreen(), 'dashboard');
                }),
                _drawerItem(Icons.people, 'Roles', currentRoute == 'roles', () {
                  _navigateTo(context, RolesScreen(), 'roles');
                }),
                _drawerItem(Icons.campaign, 'Announcement', currentRoute == 'announcement', () {
                  _navigateTo(context, AnnouncementScreen(), 'announcement');
                }),
                _drawerItem(Icons.folder, 'Bank File', currentRoute == 'bank_file', () {
                  _navigateTo(context, BankFileScreen(), 'bank_file');
                }),
                _drawerItem(Icons.payment, 'Management Payment', currentRoute == 'management_payment', () {
                  _navigateTo(context, ManagementPaymentScreen(), 'management_payment');
                }),
                _drawerItem(Icons.memory, 'Integrasi IoT', currentRoute == 'integration', () {
                  _navigateTo(context, IntegrationScreen(), 'integration');
                }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _navigateTo(context, CreditScreen(), 'credit');
                    },
                    icon: Icon(Icons.info_outline, color: Colors.white70, size: 18),
                    label: Text('Credit', style: TextStyle(color: Colors.white70)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.05),
                      padding: EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.white.withOpacity(0.1)),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _logout(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[400],
                      padding: EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Logout', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String title, bool isSelected, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: isSelected ? Colors.blueAccent : Colors.white70),
      title: Text(title, style: TextStyle(color: isSelected ? Colors.blueAccent : Colors.white, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      onTap: onTap,
      selected: isSelected,
      selectedTileColor: Colors.white.withOpacity(0.05),
    );
  }
}
