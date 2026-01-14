import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Map<String, List<Map<String, dynamic>>> grouped = {};

  void fetch() async {
    final dbPath = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dbPath, 'catat_db.db'),
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute(
          'CREATE TABLE kas (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT, nominal INTEGER, tanggal TEXT, deskripsi TEXT, status INTEGER)'
        );
      },
    );

    final data = await db.query('kas', where: "status = 1", orderBy: "tanggal DESC");
    Map<String, List<Map<String, dynamic>>> tmp = {};
    for (var i in data) {
      DateTime dt = DateTime.tryParse(i['tanggal']?.toString() ?? "") ?? DateTime.now();
      String k = DateFormat('MMMM yyyy').format(dt);
      if (tmp[k] == null) tmp[k] = [];
      tmp[k]!.add(i);
    }
    if (mounted) setState(() => grouped = tmp);
  }

  void _showInfo(Map<String, dynamic> data) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: Row(children: [
          const Icon(Icons.info_outline, color: Colors.teal),
          const SizedBox(width: 10),
          const Text("Transaction Detail"),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow("Name", data['nama']),
            _detailRow("Amount", "Rp ${data['nominal']}"),
            _detailRow("Date", data['tanggal']),
            _detailRow("Description", data['deskripsi'] ?? "-"),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CLOSE", style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    fetch();
    return Scaffold(
      appBar: AppBar(title: const Text("HISTORY")),
      body: ListView(children: grouped.keys.map((m) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.all(20), child: Text(m, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal))),
        ...grouped[m]!.map((i) => Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
          ),
          child: ListTile(
            onTap: () => _showInfo(i), 
            leading: const Icon(Icons.history_edu_rounded, color: Colors.teal),
            title: Text(i['nama'] ?? "", style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(i['tanggal'] ?? ""),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
               Text("Rp ${i['nominal']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal)),
               const SizedBox(width: 10),
               IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () async {
                  final dbPath = await getDatabasesPath();
                  final db = await openDatabase(p.join(dbPath, 'catat_db.db'));
                  await db.delete('kas', where: "id=?", whereArgs: [i['id']]);
                  fetch();
               })
            ]),
          ),
        ))
      ])).toList()),
    );
  }
}