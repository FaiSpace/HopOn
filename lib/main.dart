import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/driver.dart';
import 'screens/home.dart';
import 'screens/login.dart';
import 'services/api.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const HopOnApp());
}

class HopOnApp extends StatelessWidget {
  const HopOnApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(title: 'HopOn', theme: hopOnTheme(), debugShowCheckedModeBanner: false, home: const Gate());
}

/// Chooses the screen from login state and the user's role.
class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (c, auth) {
          if (auth.connectionState == ConnectionState.waiting) return const Loading();
          if (auth.data == null) return const LoginScreen();
          return StreamBuilder(
            stream: Api.userStream(),
            builder: (c, u) {
              if (!u.hasData || u.data!.snapshot.value == null) {
                return Scaffold(
                  body: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      const Text('Setting up your account...'),
                      TextButton(onPressed: Api.logout, child: const Text('Log out')),
                    ]),
                  ),
                );
              }
              final role = u.data!.snapshot.child('role').value ?? 'passenger';
              if (role == 'driver') return const DriverHome();
              if (role == 'admin') {
                return Scaffold(
                  appBar: AppBar(title: const Text('Admin')),
                  body: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('Please use the admin website.'),
                      TextButton(onPressed: Api.logout, child: const Text('Log out')),
                    ]),
                  ),
                );
              }
              return const HomeScreen();
            },
          );
        },
      );
}
