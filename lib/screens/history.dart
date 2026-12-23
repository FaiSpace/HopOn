import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme.dart';
import 'pass.dart';
import 'wallet.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My bookings')),
        body: StreamBuilder(
          stream: Api.myReservations(),
          builder: (c, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final list = Api.rows(s.data!.snapshot)
              ..sort((a, b) => ((b['createdAt'] ?? 0) as num).compareTo((a['createdAt'] ?? 0) as num));
            if (list.isEmpty) return const Center(child: Text('No bookings yet'));
            return ListView(padding: const EdgeInsets.all(12), children: [
              const Padding(padding: EdgeInsets.all(4), child: Text('Tap a booking: pay, or view its pass')),
              for (final r in list)
                Card(
                  color: Colors.white,
                  child: ListTile(
                    title: Text('${r['from']} → ${r['to']}  (${r['time']})'),
                    subtitle: Text('Seat ${r['seat']}  •  ${rm(r['fare'] as num)}  •  ${r['status']}'),
                    onTap: () {
                      final id = r['id'] as String;
                      if (r['status'] == 'Pending') {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => WalletScreen(resId: id)));
                      } else if (r['status'] == 'Paid' || r['status'] == 'Boarded') {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => PassScreen(resId: id)));
                      }
                    },
                  ),
                ),
            ]);
          },
        ),
      );
}
