import 'dart:io';
import 'package:flutter/material.dart';
import 'package:csv/csv.dart';

class CsvViewerScreen extends StatefulWidget {
  final String filePath;
  final String title;

  CsvViewerScreen({required this.filePath, required this.title});

  @override
  _CsvViewerScreenState createState() => _CsvViewerScreenState();
}

class _CellData {
  final String value;
  final int colspan;
  final String? className;

  _CellData(this.value, {this.colspan = 1, this.className});
}

class _CsvViewerScreenState extends State<CsvViewerScreen> {
  List<List<_CellData>> _allData = [];
  bool _isLoading = true;
  String? _error;
  bool _isHtml = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final file = File(widget.filePath);
      if (!await file.exists()) {
        setState(() {
          _error = 'File tidak ditemukan';
          _isLoading = false;
        });
        return;
      }

      final input = await file.readAsString();
      
      if (input.trim().startsWith('<html>') || input.trim().startsWith('<!DOCTYPE html>')) {
        _isHtml = true;
        _allData = _parseHtmlTable(input);
      } else {
        _isHtml = false;
        List<List<dynamic>> rawCsv;
        if (input.contains(';')) {
          rawCsv = const CsvToListConverter(fieldDelimiter: ';', shouldParseNumbers: false).convert(input);
        } else {
          rawCsv = const CsvToListConverter(fieldDelimiter: ',', shouldParseNumbers: false).convert(input);
        }
        _allData = rawCsv.map((row) => row.map((cell) => _CellData(cell.toString())).toList()).toList();
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Gagal membaca file: $e';
        _isLoading = false;
      });
    }
  }

  List<List<_CellData>> _parseHtmlTable(String html) {
    List<List<_CellData>> rows = [];
    
    final trRegExp = RegExp(r'<tr>(.*?)</tr>', dotAll: true);
    final cellRegExp = RegExp(r'<(td|th)(.*?)>(.*?)</\1>', dotAll: true);
    final colspanRegExp = RegExp(r'colspan="(\d+)"');
    final classRegExp = RegExp(r'class="(.*?)"');
    
    final trMatches = trRegExp.allMatches(html);
    for (var trMatch in trMatches) {
      String trContent = trMatch.group(1) ?? "";
      List<_CellData> row = [];
      final cellMatches = cellRegExp.allMatches(trContent);
      for (var cellMatch in cellMatches) {
        String attributes = cellMatch.group(2) ?? "";
        String content = cellMatch.group(3) ?? "";
        
        // Extract colspan
        int colspan = 1;
        final csMatch = colspanRegExp.firstMatch(attributes);
        if (csMatch != null) colspan = int.parse(csMatch.group(1)!);
        
        // Extract class
        String? className;
        final clMatch = classRegExp.firstMatch(attributes);
        if (clMatch != null) className = clMatch.group(1);
        
        // Clean content
        content = content.replaceAll(RegExp(r'<[^>]*>'), '').trim();
        
        row.add(_CellData(content, colspan: colspan, className: className));
        
        // Add empty cells to fulfill colspan (important for grid alignment)
        for (int i = 1; i < colspan; i++) {
          row.add(_CellData("", colspan: 0)); // 0 marks a "merged-into" cell
        }
      }
      if (row.isNotEmpty) rows.add(row);
    }
    
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Color(0xFF217346), // Excel Green
        elevation: 2,
        title: Text(widget.title, style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFF217346)))
          : _error != null
              ? _buildErrorState()
              : _buildExcelGrid(),
    );
  }

  Widget _buildExcelGrid() {
    if (_allData.isEmpty) return Center(child: Text("File kosong"));

    int maxCols = 0;
    _CellData? mainTitle;
    List<List<_CellData>> tableData = [];

    for (var row in _allData) {
      if (row.isNotEmpty && row[0].value.contains('Laporan Transaksi')) {
        mainTitle = row[0];
      } else {
        tableData.add(row);
        if (row.length > maxCols) maxCols = row.length;
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Padding(
          padding: EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (mainTitle != null)
                Container(
                  width: maxCols > 0 ? (100.0 * maxCols) : 600, // Estimate width
                  color: Color(0xFF0d6efd),
                  padding: EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  child: Text(
                    mainTitle.value,
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              Table(
                defaultColumnWidth: FixedColumnWidth(100),
                columnWidths: {
                  0: IntrinsicColumnWidth(),
                  1: FixedColumnWidth(180),
                },
                border: TableBorder.all(color: Colors.grey.shade300, width: 0.5),
                children: tableData.map((row) {
                  bool isHeader = _isHeaderRow(row);
                  
                  return TableRow(
                    decoration: BoxDecoration(
                      color: isHeader ? Color(0xFF3085d6) : Colors.transparent,
                    ),
                    children: _normalizeRow(row, maxCols).map((cell) {
                      // If it's a merged cell (colspan 0), provide empty container
                      if (cell.colspan == 0) return Container();

                      Color textColor = isHeader ? Colors.white : Colors.black87;
                      Color? cellBg;
                  
                      // Handle website classes
                      if (cell.className != null) {
                        if (cell.className!.contains('val-hadir')) cellBg = Color(0xFFd1e7dd);
                        else if (cell.className!.contains('val-sakit')) cellBg = Color(0xFFfff3cd);
                        else if (cell.className!.contains('val-alfa')) cellBg = Color(0xFFf8d7da);
                      }

                      return Container(
                        color: cellBg,
                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          cell.value,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: (isHeader || _isSummaryLabel(cell.value)) ? FontWeight.bold : FontWeight.normal,
                            fontSize: 11,
                          ),
                        ),
                      );
                    }).toList(),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isHeaderRow(List<_CellData> row) {
    if (row.isEmpty) return false;
    String first = row[0].value;
    return first == 'Tanggal' || first == 'Total Karyawan' || first == 'Username';
  }

  bool _isSummaryLabel(String val) {
    return val == 'Modal Awal' || val == 'Total Masuk' || val == 'Total Belanja' || val == 'Balance';
  }

  List<_CellData> _normalizeRow(List<_CellData> row, int length) {
    List<_CellData> result = List.from(row);
    while (result.length < length) {
      result.add(_CellData(""));
    }
    return result;
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.redAccent, size: 60),
          SizedBox(height: 16),
          Text(_error!, style: TextStyle(color: Colors.black54, fontSize: 14)),
        ],
      ),
    );
  }
}
