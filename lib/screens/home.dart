import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/utils.dart';
import '../theme.dart';
import 'history.dart';
import 'trips.dart';
import 'wallet.dart';

Future<void> editProfile(BuildContext context) async {
  final snap = await Api.ref('users/${Api.uid}').get();
  final nameC = TextEditingController(text: '${snap.child('name').value ?? ''}');
  var gender = '${snap.child('gender').value ?? ''}';
  if (!context.mounted) return;
  await showDialog(
    context: context,
    builder: (dc) => StatefulBuilder(
      builder: (dc, setS) => AlertDialog(
        title: const Text('Profile'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameC, decoration: deco('Name')),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            emptySelectionAllowed: true,
            segments: const [
              ButtonSegment(value: 'Male', label: Text('Male')),
              ButtonSegment(value: 'Female', label: Text('Female')),
            ],
            selected: gender.isEmpty ? <String>{} : {gender},
            onSelectionChanged: (s) => setS(() => gender = s.isEmpty ? '' : s.first),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dc), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await Api.updateProfile(nameC.text.trim(), gender);
              if (dc.mounted) Navigator.pop(dc);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('HopOn'),
          actions: [
            IconButton(icon: const Icon(Icons.person), tooltip: 'Profile', onPressed: () => editProfile(context)),
            TextButton(onPressed: Api.logout, child: const Text('Log out', style: TextStyle(color: Colors.white))),
          ],
        ),
        body: StreamBuilder(
          stream: Api.userStream(),
          builder: (c, u) {
            final user = u.data?.snapshot;
            final name = user?.child('name').value ?? '';
            final hasGender = '${user?.child('gender').value ?? ''}'.isNotEmpty;
            final wallet = ((user?.child('wallet').value ?? 0) as num).toDouble();
            return StreamBuilder(
              stream: Api.myReservations(),
              builder: (c, r) {
                final list = r.hasData ? Api.rows(r.data!.snapshot) : <Map<String, dynamic>>[];
                int count(String s) => list.where((x) => x['status'] == s).length;
                final upcoming = list.where((x) => x['status'] == 'Paid' && !isPast(x)).toList()
                  ..sort((a, b) => tripStart(a).compareTo(tripStart(b)));
                return ListView(padding: const EdgeInsets.all(16), children: [
                  Text('Hello, $name', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const Text('Where are we heading today?'),
                  const SizedBox(height: 12),
                  if (u.hasData && !hasGender)
                    Card(
                      color: const Color(0xFFFFF3CD),
                      child: ListTile(
                        title: const Text('Add your gender to book seats'),
                        trailing: TextButton(onPressed: () => editProfile(context), child: const Text('Set now')),
                      ),
                    ),
                  Row(children: [StatCard(rm(wallet), 'Wallet balance'), StatCard('${upcoming.length}', 'Upcoming trips')]),
                  Row(children: [StatCard('${count('Pending')}', 'Awaiting payment'), StatCard('${count('Boarded')}', 'Trips taken')]),
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(upcoming.isEmpty
                          ? 'No upcoming trips'
                          : 'Next: ${dateLabel(upcoming.first)} ${upcoming.first['time']}  ${upcoming.first['from']} → ${upcoming.first['to']} (seat ${upcoming.first['seat']})'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TripsScreen())),
                    child: const Text('Book a seat'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
                    child: const Text('My bookings'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen())),
                    child: const Text('Wallet'),
                  ),
                ]);
              },
            );
          },
        ),
      );
}
