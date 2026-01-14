import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _u = TextEditingController();
  final TextEditingController _p = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF6C63FF), Color(0xFF3F3D56)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30),
            child: Card(
              elevation: 20,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(children: [
                  const Icon(Icons.account_balance_wallet_rounded, size: 80, color: Color(0xFF6C63FF)),
                  const SizedBox(height: 20),
                  const Text("WELCOME BACK", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF3F3D56))),
                  const SizedBox(height: 30),
                  TextField(controller: _u, decoration: InputDecoration(labelText: "Username", prefixIcon: const Icon(Icons.person), border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)))),
                  const SizedBox(height: 20),
                  TextField(controller: _p, obscureText: true, decoration: InputDecoration(labelText: "Passcode", prefixIcon: const Icon(Icons.lock), border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)))),
                  const SizedBox(height: 40),
                  SizedBox(width: double.infinity, height: 55, child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                    onPressed: () async {
                      if (_u.text.isNotEmpty) {
                        SharedPreferences prefs = await SharedPreferences.getInstance();
                        await prefs.setBool('isLoggedIn', true);
                        await prefs.setString('username', _u.text);
                        if (!mounted) return;
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const HomeScreen()));
                      }
                    }, child: const Text("LOGIN NOW", style: TextStyle(fontWeight: FontWeight.bold)),
                  ))
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}