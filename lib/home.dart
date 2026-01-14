import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'history.dart';
import 'profile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _curr = 0;
  final GlobalKey<_WatchlistPageState> _watchlistKey = GlobalKey<_WatchlistPageState>();

  @override
  Widget build(BuildContext context) {
    final List<Widget> _pgs = [
      WatchlistPage(key: _watchlistKey), 
      const HistoryScreen(), 
      const ProfilScreen()
    ];

    return Scaffold(
      body: IndexedStack(index: _curr, children: _pgs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _curr,
        onDestinationSelected: (i) {
          setState(() => _curr = i);
          if (i == 0) {
            _watchlistKey.currentState?.refresh();
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: "Dashboard"),
          NavigationDestination(icon: Icon(Icons.receipt_long_rounded), label: "Riwayat"),
          NavigationDestination(icon: Icon(Icons.person_pin_rounded), label: "Profil"),
        ],
      ),
    );
  }
}

class WatchlistPage extends StatefulWidget {
  const WatchlistPage({super.key});
  @override
  State<WatchlistPage> createState() => _WatchlistPageState();
}

class _WatchlistPageState extends State<WatchlistPage> {
  Database? db;
  String userName = "";
  int totalWatchlist = 0; 
  int currentMonthCalculation = 0; 
  int limitNominal = 0; 
  Map<String, List<Map<String, dynamic>>> grouped = {};

  @override
  void initState() {
    super.initState();
    initDb();
  }

  void refresh() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final dbPath = await getDatabasesPath();
    
    // PERBAIKAN: Menambahkan onCreate agar tabel dibuat otomatis di HP fisik
    db = await openDatabase(
      p.join(dbPath, 'catat_db.db'),
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute(
          'CREATE TABLE kas (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT, nominal INTEGER, tanggal TEXT, deskripsi TEXT, status INTEGER)'
        );
      },
    );

    final data = await db!.query('kas', where: "status = 0", orderBy: "tanggal DESC");
    
    String monthKey = DateFormat('yyyy-MM').format(DateTime.now());
    final resMonth = await db!.rawQuery(
      "SELECT SUM(nominal) as s FROM kas WHERE status=1 AND tanggal LIKE '$monthKey%'"
    );
    int historyBulanIni = (resMonth.first['s'] ?? 0) as int;

    int sumAllWatchlist = 0;
    int sumWatchlistBulanIni = 0;
    Map<String, List<Map<String, dynamic>>> tmp = {};

    for (var i in data) {
      int nominal = (i['nominal'] as int);
      String tgl = i['tanggal'].toString(); 
      sumAllWatchlist += nominal;
      if (tgl.startsWith(monthKey)) {
        sumWatchlistBulanIni += nominal;
      }
      DateTime dt = DateTime.tryParse(tgl) ?? DateTime.now();
      String k = DateFormat('MMMM yyyy').format(dt);
      tmp.putIfAbsent(k, () => []).add(i);
    }

    if (mounted) {
      setState(() {
        limitNominal = prefs.getInt('limitNominal') ?? 0;
        userName = prefs.getString('username') ?? "User";
        grouped = tmp;
        totalWatchlist = sumAllWatchlist;
        currentMonthCalculation = historyBulanIni + sumWatchlistBulanIni;
      });
    }
  }

  void initDb() async { refresh(); }

  void _deleteData(int id) async {
    await db!.delete('kas', where: 'id = ?', whereArgs: [id]);
    refresh();
  }

  void _form(int? id, Map<String, dynamic>? d) {
    final n = TextEditingController(text: d?['nama'] ?? '');
    final v = TextEditingController(text: d?['nominal']?.toString() ?? '');
    final ds = TextEditingController(text: d?['deskripsi'] ?? '');
    DateTime dt = DateTime.tryParse(d?['tanggal']?.toString() ?? "") ?? DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          title: Text(id == null ? "Item Baru" : "Edit Item"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: n, decoration: const InputDecoration(labelText: "Nama Barang")),
                TextField(controller: v, decoration: const InputDecoration(labelText: "Nominal"), keyboardType: TextInputType.number),
                TextField(controller: ds, decoration: const InputDecoration(labelText: "Deskripsi")),
                const SizedBox(height: 15),
                TextButton.icon(
                  onPressed: () async {
                    DateTime? p = await showDatePicker(context: context, initialDate: dt, firstDate: DateTime(2020), lastDate: DateTime(2100));
                    if (p != null) setS(() => dt = p);
                  },
                  icon: const Icon(Icons.calendar_today),
                  label: Text(DateFormat('dd MMMM yyyy').format(dt)),
                )
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
            ElevatedButton(
              onPressed: () async {
                final r = {'nama': n.text, 'nominal': int.tryParse(v.text) ?? 0, 'tanggal': DateFormat('yyyy-MM-dd').format(dt), 'deskripsi': ds.text, 'status': 0};
                if (db != null) {
                  id == null ? await db!.insert('kas', r) : await db!.update('kas', r, where: "id=?", whereArgs: [id]);
                  if (!mounted) return;
                  Navigator.pop(context);
                  refresh();
                }
              },
              child: const Text("Simpan"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isOverLimit = limitNominal > 0 && currentMonthCalculation > limitNominal;
    var f = NumberFormat('#,###');

    return Scaffold(
      body: Column(
        children: [
          Stack(
            children: [
              Container(
                height: 200,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF00D2FF)]),
                  borderRadius: BorderRadius.only(bottomLeft: Radius.circular(40), bottomRight: Radius.circular(40)),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text("Limit Aktif: Rp ${f.format(limitNominal)}", style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
                            Text("Halo, $userName", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                          ]),
                          const CircleAvatar(backgroundColor: Colors.white24, child: Icon(Icons.person, color: Colors.white)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white24)),
                        child: Row(children: [
                          const Icon(Icons.shopping_bag_outlined, color: Colors.white),
                          const SizedBox(width: 12),
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text("Total Rencana Belanja", style: TextStyle(color: Colors.white70, fontSize: 11)),
                            Text("Rp ${f.format(totalWatchlist)}", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          ])
                        ]),
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (isOverLimit)
            Container(
              margin: const EdgeInsets.fromLTRB(20, 15, 20, 5),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Waspada! Rencana belanja BULAN INI (Rp ${f.format(currentMonthCalculation)}) sudah melewati limit Rp ${f.format(limitNominal)}.",
                      style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: ListView(
                padding: const EdgeInsets.only(top: 10),
                children: grouped.keys.map((m) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10), child: Text(m, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF6C63FF)))),
                    ...grouped[m]!.map((i) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)]),
                      child: ListTile(
                        title: Text(i['nama'] ?? "", style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text("Rp ${f.format(i['nominal'])} (${i['tanggal']})"),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                              onPressed: () async {
                                await db!.update('kas', {'status': 1}, where: "id=?", whereArgs: [i['id']]);
                                refresh();
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _deleteData(i['id']),
                            ),
                          ],
                        ),
                        onTap: () => _form(i['id'], i),
                      ),
                    ))
                  ],
                )).toList(),
              ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF6C63FF),
        onPressed: () => _form(null, null),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}