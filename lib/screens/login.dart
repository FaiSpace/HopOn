import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  String mode = 'login'; // login | register | driver
  String gender = '';
  bool busy = false;
  bool showPass = false;

  Future<void> go() async {
    setState(() => busy = true);
    try {
      final e = email.text.trim();
      if (mode == 'register') {
        if (name.text.trim().isEmpty) throw 'Enter your name';
        if (gender.isEmpty) throw 'Please choose your gender';
        await Api.register(name.text.trim(), e, pass.text, gender);
      } else if (mode == 'driver') {
        await Api.login('${e.toLowerCase()}@hopon.my', pass.text);
      } else {
        await Api.login(e, pass.text);
      }
    } on FirebaseAuthException catch (ex) {
      if (mounted) toast(context, ex.message ?? ex.code);
    } catch (ex) {
      if (mounted) toast(context, '$ex');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final driver = mode == 'driver', register = mode == 'register';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const Text('HopOn', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: kGreen)),
              const Text('Shared rides to campus'),
              const SizedBox(height: 28),
              if (register) ...[
                TextField(controller: name, decoration: deco('Name')),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  emptySelectionAllowed: true,
                  segments: const [
                    ButtonSegment(value: 'Male', label: Text('Male')),
                    ButtonSegment(value: 'Female', label: Text('Female')),
                  ],
                  selected: gender.isEmpty ? <String>{} : {gender},
                  onSelectionChanged: (s) => setState(() => gender = s.isEmpty ? '' : s.first),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: email,
                keyboardType: driver ? TextInputType.text : TextInputType.emailAddress,
                decoration: deco(driver ? 'Driver ID (e.g. driver1)' : 'Email',
                    hint: driver ? 'driver1' : 'you@s.unikl.edu.my'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pass,
                obscureText: !showPass,
                decoration: deco('Password (min 6 characters)').copyWith(
                  suffixIcon: IconButton(
                    icon: Icon(showPass ? Icons.visibility : Icons.visibility_off),
                    tooltip: showPass ? 'Hide password' : 'Show password',
                    onPressed: () => setState(() => showPass = !showPass),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: busy ? null : go,
                child: Text(busy ? 'Please wait...' : (register ? 'Create Account' : (driver ? 'Driver Log In' : 'Log In'))),
              ),
              const SizedBox(height: 8),
              if (mode != 'register')
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: () => setState(() => mode = 'register'),
                  child: const Text('Create Account'),
                ),
              TextButton(
                onPressed: () => setState(() => mode = driver ? 'login' : (register ? 'login' : 'driver')),
                child: Text(mode == 'login' ? 'Driver Log In' : 'Back to passenger log in'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}