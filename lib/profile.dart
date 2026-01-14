import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart';
import 'login.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});
  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  int tBln = 0, tThn = 0, limitNominal = 0;
  String user = "";

  void _load() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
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

    String b = DateFormat('yyyy-MM').format(DateTime.now());
    String t = DateFormat('yyyy').format(DateTime.now());

    final rb = await db.rawQuery("SELECT SUM(nominal) as s FROM kas WHERE status=1 AND tanggal LIKE '$b%'");
    final rt = await db.rawQuery("SELECT SUM(nominal) as s FROM kas WHERE status=1 AND tanggal LIKE '$t%'");
    
    if (mounted) {
      setState(() {
        user = prefs.getString('username') ?? "USER";
        limitNominal = prefs.getInt('limitNominal') ?? 500000;
        tBln = (rb.first['s'] ?? 0) as int;
        tThn = (rt.first['s'] ?? 0) as int;
      });
    }
  }

  void _editLimit() {
    final c = TextEditingController(text: limitNominal.toString());
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text("Set Spending Limit"),
      content: TextField(controller: c, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Amount")),
      actions: [ElevatedButton(onPressed: () async {
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setInt('limitNominal', int.tryParse(c.text) ?? 500000);
        Navigator.pop(context); _load();
      }, child: const Text("UPDATE"))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    _load();
    bool isOver = tBln > limitNominal;
    return Scaffold(
      appBar: AppBar(title: const Text("USER PROFILE")),
      body: SingleChildScrollView(
        child: Column(children: [
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF00D2FF)])),
            child: const CircleAvatar(radius: 50, backgroundColor: Colors.white, child: Icon(Icons.person, size: 50, color: Color(0xFF6C63FF))),
          ),
          const SizedBox(height: 10),
          Text(user, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const Divider(height: 50, thickness: 1, indent: 30, endIndent: 30),
          
          _card("MONTHLY EXPENSE", tBln, isOver, [const Color(0xFF6C63FF), const Color(0xFF3F3D56)]),
          _card("YEARLY EXPENSE", tThn, false, [const Color(0xFF00D2FF), const Color(0xFF3A7BD5)]),
          
          Padding(
            padding: const EdgeInsets.all(20),
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: ListTile(
                title: const Text("Spending Limit", style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("Rp $limitNominal"),
                trailing: IconButton(icon: const Icon(Icons.edit_note_rounded, color: Color(0xFF6C63FF), size: 30), onPressed: _editLimit),
              ),
            ),
          ),
          
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 55), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
              onPressed: () async {
                SharedPreferences prefs = await SharedPreferences.getInstance();
                await prefs.clear();
                if (!mounted) return;
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (c) => const LoginScreen()), (r) => false);
              }, child: const Text("LOGOUT SYSTEM", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          )
        ]),
      ),
    );
  }

  Widget _card(String t, int v, bool o, List<Color> colors) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: o ? [Colors.red, Colors.redAccent] : colors),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: (o ? Colors.red : colors[0]).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text("Rp $v", style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        ]),
        Icon(o ? Icons.warning_amber_rounded : Icons.account_balance_rounded, color: Colors.white, size: 40),
      ]),
    );
  }
}