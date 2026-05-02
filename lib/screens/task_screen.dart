import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../api_service.dart';
import '../widgets/glass_container.dart';

class TaskScreen extends StatefulWidget {
  @override
  _TaskScreenState createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  List<dynamic> _tasks = [];
  bool _isLoading = true;
  String? _error;

  // Controllers for Task Form
  final TextEditingController _taskNameController = TextEditingController();
  final TextEditingController _consumerController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  String _selectedStatus = 'pending';
  File? _selectedImage;
  String? _editingTaskId;
  String? _currentImageUrl;

  // Controllers for Payment Form
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _paymentDateController = TextEditingController();
  String _selectedPaymentMethod = 'transfer';
  String _selectedPaymentStatus = 'unpaid';

  @override
  void initState() {
    super.initState();
    _fetchTasks();
  }

  Future<void> _fetchTasks() async {
    if (_tasks.isEmpty) {
      setState(() => _isLoading = true);
    }
    try {
      final response = await ApiService.getTasks();
      if (response['status'] == 200) {
        setState(() {
          _tasks = response['data'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['message'] ?? 'Failed to load tasks';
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

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    if (dateStr.length >= 10 && dateStr.contains('-')) {
      List<String> parts = dateStr.substring(0, 10).split('-');
      if (parts.length == 3) {
        return '${parts[2]}/${parts[1]}/${parts[0]}';
      }
    }
    return dateStr;
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _selectedImage = File(pickedFile.path));
    }
  }

  Color _getStatusColor(String status) {
    status = status.toLowerCase();
    if (status.contains('payment pending')) return Colors.redAccent;
    if (status.contains('pending')) return Colors.yellow;
    if (status.contains('process')) return Colors.orange;
    if (status.contains('finishing')) return Colors.greenAccent;
    if (status.contains('done')) return Colors.blueAccent;
    return Colors.white70;
  }

  Widget _buildStatusWidget(String status) {
    status = status.toUpperCase();
    Color color = _getStatusColor(status);
    
    if (status == 'PAYMENT PENDING') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('● PAYMENT', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
          Padding(
            padding: const EdgeInsets.only(left: 10.0),
            child: Text('PENDING', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
        ],
      );
    }

    return Text('● $status', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold));
  }

  void _showTaskModal({Map<String, dynamic>? task}) {
    if (task != null) {
      _editingTaskId = task['id'].toString();
      _taskNameController.text = task['task_name'] ?? '';
      _consumerController.text = task['consumer'] ?? '';
      _noteController.text = task['note'] ?? '';
      _dateController.text = task['date_entry']?.substring(0, 10) ?? '';
      _selectedStatus = task['status'] ?? 'pending';
      _currentImageUrl = task['image'];
    } else {
      _editingTaskId = null;
      _taskNameController.clear();
      _consumerController.clear();
      _noteController.clear();
      _dateController.text = DateTime.now().toString().substring(0, 10);
      _selectedStatus = 'pending';
      _currentImageUrl = null;
    }
    _selectedImage = null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => GlassContainer(
          height: MediaQuery.of(context).size.height * 0.85,
          borderRadius: 32,
          padding: EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_editingTaskId == null ? 'ADD TASK' : 'EDIT TASK', 
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  IconButton(icon: Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(context)),
                ],
              ),
              Expanded(
                child: ListView(
                  children: [
                    _buildTextField('Task Name', _taskNameController),
                    _buildTextField('Consumer', _consumerController),
                    _buildTextField('Note', _noteController, maxLines: 3),
                    _buildTextField('Date', _dateController, isDate: true),
                    _buildDropdown(
                      'Status', 
                      _selectedStatus, 
                      (_editingTaskId == null) 
                        ? ['pending', 'payment pending'] 
                        : (['pending', 'payment pending'].contains(_selectedStatus) 
                            ? ['pending', 'payment pending'] 
                            : ['process', 'finishing', 'done']),
                      (val) => setModalState(() => _selectedStatus = val!),
                      isEnabled: _editingTaskId == null || !(['pending', 'payment pending'].contains(_selectedStatus))
                    ),
                    if (_editingTaskId != null && ['pending', 'payment pending'].contains(_selectedStatus))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Text(
                          '* Status terkunci. Lakukan pembayaran untuk mengubah status menjadi PROCESS.',
                          style: TextStyle(color: Colors.orangeAccent, fontSize: 10, fontStyle: FontStyle.italic),
                        ),
                      ),
                    SizedBox(height: 16),
                    Text('IMAGE', style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    GestureDetector(
                      onTap: () async {
                        final picker = ImagePicker();
                        final pickedFile = await picker.pickImage(source: ImageSource.gallery);
                        if (pickedFile != null) {
                          setModalState(() => _selectedImage = File(pickedFile.path));
                        }
                      },
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(
                          color: Colors.white12,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: _selectedImage != null
                          ? ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(_selectedImage!, fit: BoxFit.cover))
                          : _currentImageUrl != null && _currentImageUrl!.isNotEmpty && _currentImageUrl != 'null'
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(16), 
                                child: Image.network(
                                  '${ApiService.baseUrl}/task-photo/${_currentImageUrl!.split('/').last}', 
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Center(child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.broken_image_outlined, color: Colors.white24, size: 40),
                                      SizedBox(height: 8),
                                      Text('Image not found', style: TextStyle(color: Colors.white24, fontSize: 10)),
                                    ],
                                  )),
                                )
                              )
                            : Center(child: Icon(Icons.add_a_photo_outlined, color: Colors.white70, size: 40)),
                      ),
                    ),
                    SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => _handleSaveTask(),
                      child: Text('SAVE CHANGES', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPaymentModal(String taskId) async {
    _amountController.clear();
    _paymentDateController.text = DateTime.now().toString().substring(0, 10);
    _selectedPaymentMethod = 'transfer';
    _selectedPaymentStatus = 'unpaid';

    // Fetch existing payment
    final res = await ApiService.getPaymentByTask(taskId);
    if (res['status'] == 200 && res['data'] != null && (res['data'] as List).isNotEmpty) {
      final pay = res['data'][0];
      _amountController.text = _fmt(pay['amount']);
      _selectedPaymentMethod = pay['payment_method'] ?? 'transfer';
      _selectedPaymentStatus = pay['status'] ?? 'unpaid';
      _paymentDateController.text = pay['payment_date']?.substring(0, 10) ?? '';
    }

    bool isPaid = _selectedPaymentStatus == 'paid';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => GlassContainer(
          height: 550,
          borderRadius: 32,
          padding: EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DATA PAYMENT', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              SizedBox(height: 24),
              _buildTextField('Amount (Rp)', _amountController, isNumber: true, isEnabled: !isPaid),
              _buildDropdown('Method', _selectedPaymentMethod, ['transfer', 'cash', 'e-wallet'], (val) => setModalState(() => _selectedPaymentMethod = val!), isEnabled: !isPaid),
              _buildDropdown('Status', _selectedPaymentStatus, ['unpaid', 'paid'], (val) => setModalState(() => _selectedPaymentStatus = val!), isEnabled: !isPaid),
              _buildTextField('Date', _paymentDateController, isDate: true, isEnabled: !isPaid),
              if (isPaid)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Center(
                    child: Text('Data sudah dibayar (Read Only)', 
                      style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ),
              Spacer(),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isPaid ? Colors.grey : Colors.blue,
                  foregroundColor: Colors.white,
                  minimumSize: Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: isPaid ? null : () => _handleSavePayment(taskId),
                child: Text(isPaid ? 'LOCKED' : 'SAVE PAYMENT', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteDialog(String id, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF1a1f36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Delete Task?', style: TextStyle(color: Colors.white)),
        content: Text('Are you sure you want to delete "$name"?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('CANCEL', style: TextStyle(color: Colors.white38))),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final res = await ApiService.deleteTask(id);
              if (res['status'] == 200) _fetchTasks();
            },
            child: Text('DELETE', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showActionMenu(Map<String, dynamic> task) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => GlassContainer(
        height: 280,
        borderRadius: 32,
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
            SizedBox(height: 24),
            Text('PILIH AKSI', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMenuIcon(Icons.edit_note, 'DETAIL', Colors.white.withOpacity(0.2), () {
                  Navigator.pop(context);
                  _showTaskModal(task: task);
                }),
                _buildMenuIcon(Icons.payments_outlined, 'PAYMENT', Colors.blue.withOpacity(0.5), () {
                  Navigator.pop(context);
                  _showPaymentModal(task['id'].toString());
                }),
                _buildMenuIcon(Icons.delete_sweep_outlined, 'HAPUS', Colors.red.withOpacity(0.5), () {
                  Navigator.pop(context);
                  _showDeleteDialog(task['id'].toString(), task['task_name'] ?? '');
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuIcon(IconData icon, String label, Color bgColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          SizedBox(height: 8),
          Text(label, style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Future<void> _handleSaveTask() async {
    final res = await ApiService.saveTask(
      id: _editingTaskId,
      taskName: _taskNameController.text,
      consumer: _consumerController.text,
      status: _selectedStatus,
      dateEntry: _dateController.text,
      note: _noteController.text,
      imagePath: _selectedImage?.path,
    );
    if (res['status'] == 200) {
      Navigator.pop(context);
      _fetchTasks();
      if (_editingTaskId == null && res['task_id'] != null) {
        Future.delayed(Duration(milliseconds: 500), () {
          _showPaymentModal(res['task_id'].toString());
        });
      }
    }
  }

  Future<void> _handleSavePayment(String taskId) async {
    final amount = int.tryParse(_amountController.text.replaceAll('.', ''));
    if (amount == null) return;
    final res = await ApiService.savePayment(
      taskId: taskId,
      amount: amount.toString(),
      paymentMethod: _selectedPaymentMethod,
      status: _selectedPaymentStatus,
      paymentDate: _paymentDateController.text,
    );
    if (res['status'] == 200) {
      Navigator.pop(context);
      _fetchTasks();
    }
  }

  String _fmt(dynamic amount) {
    num v = 0;
    if (amount is num) v = amount;
    else if (amount is String) v = num.tryParse(amount) ?? 0;
    return NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0).format(v).trim();
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1, bool isDate = false, bool isNumber = false, bool isEnabled = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold)),
          TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: isNumber ? TextInputType.number : TextInputType.text,
            inputFormatters: isNumber ? [FilteringTextInputFormatter.digitsOnly, CurrencyInputFormatter()] : null,
            style: TextStyle(color: isEnabled ? Colors.white : Colors.white38),
            readOnly: isDate || !isEnabled,
            onTap: (isDate && isEnabled) ? () async {
              DateTime? picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime(2101),
              );
              if (picked != null) controller.text = picked.toString().substring(0, 10);
            } : null,
            decoration: InputDecoration(
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
              enabled: isEnabled,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, Function(String?) onChanged, {bool isEnabled = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.bold)),
          DropdownButton<String>(
            value: value,
            isExpanded: true,
            dropdownColor: Color(0xFF1a1f36),
            style: TextStyle(color: isEnabled ? Colors.white : Colors.white38),
            underline: Container(height: 1, color: isEnabled ? Colors.white24 : Colors.transparent),
            items: items.map((e) => DropdownMenuItem(value: e, child: Text(e.toUpperCase()))).toList(),
            onChanged: isEnabled ? onChanged : null,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String todayDate = "${DateTime.now().day.toString().padLeft(2, '0')}/${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year}";

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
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
                Padding(
                  padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            IconButton(icon: Icon(Icons.arrow_back, color: Colors.white70), onPressed: () => Navigator.pop(context)),
                            Text('Task List', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w300)),
                          ],
                        ),
                        Text(todayDate, style: TextStyle(color: Colors.white70, fontSize: 14)),
                      ],
                    ),
                    SizedBox(height: 24),
                    Expanded(
                      child: GlassContainer(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(flex: 24, child: Text('TASK', style: TextStyle(color: Colors.white60, fontSize: 9, fontWeight: FontWeight.bold))),
                                Expanded(flex: 24, child: Text('CONSUMER', style: TextStyle(color: Colors.white60, fontSize: 9, fontWeight: FontWeight.bold))),
                                Expanded(flex: 24, child: Text('STATUS', style: TextStyle(color: Colors.white60, fontSize: 9, fontWeight: FontWeight.bold))),
                                Expanded(flex: 16, child: Text('DATE', style: TextStyle(color: Colors.white60, fontSize: 9, fontWeight: FontWeight.bold))),
                                Expanded(flex: 12, child: Text('ACTION', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 9, fontWeight: FontWeight.bold))),
                              ],
                            ),
                            Divider(color: Colors.white24, height: 24),
                            Expanded(
                              child: _isLoading 
                                ? Center(child: CircularProgressIndicator(color: Colors.white))
                                : _error != null 
                                  ? Center(child: Text(_error!, style: TextStyle(color: Colors.red)))
                                  : RefreshIndicator(
                                      onRefresh: _fetchTasks,
                                      color: Colors.blueAccent,
                                      child: ListView.builder(
                                        physics: AlwaysScrollableScrollPhysics(),
                                        itemCount: _tasks.length,
                                        itemBuilder: (context, index) {
                                        final task = _tasks[index];
                                        String status = (task['status'] ?? 'PROCESS').toString().toUpperCase();
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                                          child: Row(
                                            children: [
                                              Expanded(flex: 24, child: Text(task['task_name'] ?? '-', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
                                              Expanded(flex: 24, child: Text(task['consumer'] ?? '-', style: TextStyle(color: Colors.white70, fontSize: 10), overflow: TextOverflow.ellipsis)),
                                              Expanded(flex: 24, child: _buildStatusWidget(status)),
                                              Expanded(flex: 16, child: Text(_formatDate(task['date_entry']), style: TextStyle(color: Colors.white70, fontSize: 9))),
                                              Expanded(
                                                flex: 12,
                                                child: Center(
                                                  child: GestureDetector(
                                                    onTap: () => _showActionMenu(task),
                                                    child: Container(
                                                      padding: EdgeInsets.all(4),
                                                      decoration: BoxDecoration(
                                                        color: Colors.white.withOpacity(0.1),
                                                        borderRadius: BorderRadius.circular(6),
                                                        border: Border.all(color: Colors.white12),
                                                      ),
                                                      child: Icon(Icons.more_vert, color: Colors.white, size: 14),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ), // Close RefreshIndicator
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 110),
                  ],
                ),
              ),
              Positioned(
                bottom: 16,
                left: 16,
                child: GestureDetector(
                  onTap: () => _showTaskModal(),
                  child: GlassContainer(
                    width: 120,
                    height: 80,
                    padding: EdgeInsets.all(12),
                    borderRadius: 16,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_circle_outline, color: Colors.white, size: 28),
                        SizedBox(height: 4),
                        Text('ADD TASK', style: TextStyle(color: Colors.white, fontSize: 10, letterSpacing: 1.0)),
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

  Widget _buildActionButton(String label, Color bgColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor, 
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 12),
          ],
        ),
      ),
    );
  }
}

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) return newValue.copyWith(text: '');
    String onlyDigits = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
    if (onlyDigits.isEmpty) return newValue.copyWith(text: '');
    
    double value = double.parse(onlyDigits);
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0);
    String newText = formatter.format(value).trim();
    
    return newValue.copyWith(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}
