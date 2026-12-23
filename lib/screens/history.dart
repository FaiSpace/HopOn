import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/utils.dart';
import '../theme.dart';
import 'pass.dart';
import 'wallet.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  bool _isPastBooking(Map<String, dynamic> r) {
    final st = r['status'];
    if (st == 'Boarded' || st == 'Cancelled' || st == 'Missed') return true;
    return isPast(r);
  }

  Widget _tile(BuildContext context, Map<String, dynamic> r, {required bool past}) {
    final st = '${r['status'] ?? ''}';
    final isBoarded = st == 'Boarded';
    final isMissedOrCancelled = st == 'Cancelled' || st == 'Missed' || (past && !isBoarded);
    final statusLabel = isBoarded
        ? 'Boarded'
        : isMissedOrCancelled
            ? (st == 'Cancelled' ? 'Cancelled' : 'Past (Missed)')
            : st;
    final statusColor = isBoarded
        ? const Color(0xFF2E7D32) // green
        : isMissedOrCancelled
            ? const Color(0xFFD32F2F) // red
            : (st == 'Paid' ? kGreen : const Color(0xFFEF6C00));

    final card = Card(
      color: Colors.white,
      child: ListTile(
        title: Text('${r['from']} → ${r['to']}  (${r['time']})'),
        subtitle: RichText(
          text: TextSpan(
            style: DefaultTextStyle.of(context).style.copyWith(fontSize: 13, color: Colors.black54),
            children: [
              TextSpan(text: '${dateLabel(r)}  •  Seat ${r['seat']}  •  ${rm(r['fare'] as num)}  •  '),
              TextSpan(
                text: statusLabel,
                style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        trailing: isMissedOrCancelled && st != 'Cancelled'
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFBE4E2),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Text('Past', style: TextStyle(color: Color(0xFFD32F2F), fontSize: 11, fontWeight: FontWeight.bold)),
              )
            : const Icon(Icons.chevron_right),
        onTap: () {
          final id = r['id'] as String;
          if (st == 'Pending') {
            Navigator.push(context, MaterialPageRoute(builder: (_) => WalletScreen(resId: id)));
          } else if (st == 'Paid' || st == 'Boarded' || st == 'Missed') {
            Navigator.push(context, MaterialPageRoute(builder: (_) => PassScreen(resId: id)));
          }
        },
      ),
    );

    if (!past) return card;
    return Opacity(opacity: 0.72, child: card);
  }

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

            final current = list.where((r) => !_isPastBooking(r)).toList();
            final past = list.where(_isPastBooking).toList();

            return ListView(padding: const EdgeInsets.all(12), children: [
              const Padding(
                padding: EdgeInsets.all(4),
                child: Text('Tap a booking to pay or view its boarding pass'),
              ),
              const SizedBox(height: 6),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Text('Current & upcoming', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kGreen)),
              ),
              if (current.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Text('No current or upcoming bookings', style: TextStyle(color: Colors.black54)),
                ),
              for (final r in current) _tile(context, r, past: false),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Row(children: [
                  Expanded(child: Divider(thickness: 1.2)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text('Past bookings', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black54)),
                  ),
                  Expanded(child: Divider(thickness: 1.2)),
                ]),
              ),
              if (past.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Text('No past bookings yet', style: TextStyle(color: Colors.black54)),
                ),
              for (final r in past) _tile(context, r, past: true),
            ]);
          },
        ),
      );
}