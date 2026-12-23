import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/utils.dart';
import '../theme.dart';
import '../widgets/seat_map.dart';
import 'wallet.dart';

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  Widget _tile(BuildContext context, Map<String, dynamic> t, int cap, int used) {
    final past = isPast(t);
    final full = used >= cap;
    final left = cap - used;
    final red = full && !past;
    final card = Card(
      color: red ? const Color(0xFFFFE0E0) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: red ? const BorderSide(color: Colors.red, width: 1.5) : BorderSide.none,
      ),
      child: ListTile(
        enabled: !past && !full,
        title: Text('${t['time']}   ${t['from']} → ${t['to']}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(past
            ? 'Departed'
            : full
                ? 'FULL'
                : '${rm(t['fare'] as num)}  •  $left seat${left == 1 ? '' : 's'} left'),
        trailing: Icon(red ? Icons.block : Icons.chevron_right, color: red ? Colors.red : null),
        onTap: past || full
            ? null
            : () => Navigator.push(context, MaterialPageRoute(builder: (_) => SeatsScreen(trip: t))),
      ),
    );
    if (!past) return card;
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 1.6, sigmaY: 1.6),
        child: Opacity(opacity: 0.45, child: card),
      ),
    );
  }

  Widget _dateHeader(String label, bool isFirst) => Padding(
        padding: EdgeInsets.only(top: isFirst ? 8 : 16, bottom: 6),
        child: Row(children: [
          Expanded(child: Divider(thickness: 1.2, color: kGreen.withValues(alpha: 0.35))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: kGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(label, style: const TextStyle(color: kGreen, fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ),
          Expanded(child: Divider(thickness: 1.2, color: kGreen.withValues(alpha: 0.35))),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Available trips')),
        bottomNavigationBar: const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(10),
            child: Legend([(Color(0xFFEF9A9A), 'Red = trip is full'), (Color(0xFFBDBDBD), 'Blurred = already departed')]),
          ),
        ),
        body: StreamBuilder(
          stream: Api.tripsStream(),
          builder: (c, ts) => StreamBuilder(
            stream: Api.vehiclesStream(),
            builder: (c, vs) => StreamBuilder(
              stream: Api.allSeatsStream(),
              builder: (c, ss) {
                if (!ts.hasData || !vs.hasData || !ss.hasData) return const Center(child: CircularProgressIndicator());
                final caps = {
                  for (final v in Api.rows(vs.data!.snapshot)) v['id'] as String: (v['capacity'] as num?)?.toInt() ?? 4
                };
                final taken = <String, int>{
                  for (final x in ss.data!.snapshot.children) x.key!: x.children.length,
                };
                final trips = Api.rows(ts.data!.snapshot)
                    .where((t) => t['status'] == 'Scheduled' && t['date'] != null && !isHidden(t))
                    .toList()
                  ..sort((a, b) => tripStart(a).compareTo(tripStart(b)));
                if (trips.isEmpty) return const Center(child: Text('No trips available'));

                final items = <Widget>[
                  const Padding(padding: EdgeInsets.all(4), child: Text('Tap a trip to choose your seat')),
                ];
                String? lastDate;
                for (final t in trips) {
                  final dKey = '${t['date']}';
                  if (dKey != lastDate) {
                    items.add(_dateHeader('${dateLabel(t)} ($dKey)', lastDate == null));
                    lastDate = dKey;
                  }
                  items.add(_tile(context, t, caps[t['plate']] ?? 4, taken[t['id']] ?? 0));
                }

                return ListView(padding: const EdgeInsets.all(12), children: items);
              },
            ),
          ),
        ),
      );
}

class SeatsScreen extends StatefulWidget {
  final Map<String, dynamic> trip;
  const SeatsScreen({super.key, required this.trip});
  @override
  State<SeatsScreen> createState() => _SeatsScreenState();
}

class _SeatsScreenState extends State<SeatsScreen> {
  int? chosen;
  bool busy = false;

  Future<void> reserve() async {
    setState(() => busy = true);
    final err = await Api.reserve(widget.trip['id'], widget.trip, chosen!);
    if (!mounted) return;
    setState(() => busy = false);
    if (err != null) {
      toast(context, err);
      setState(() => chosen = null);
      return;
    }
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => WalletScreen(resId: Api.lastReservationId)));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trip;
    return Scaffold(
      appBar: AppBar(title: Text('${t['from']} → ${t['to']}')),
      body: FutureBuilder<int>(
        future: Api.capacityOf('${t['plate']}'),
        builder: (c, cap) {
          if (!cap.hasData) return const Center(child: CircularProgressIndicator());
          return StreamBuilder(
            stream: Api.seatsStream(t['id']),
            builder: (c, s) => StreamBuilder(
              stream: Api.manifest(t['id']),
              builder: (c, ms) {
                final taken = <String>{
                  if (s.hasData) for (final x in s.data!.snapshot.children) x.key!,
                };
                final genderBySeat = <String, String>{};
                if (ms.hasData) {
                  for (final r in Api.rows(ms.data!.snapshot)) {
                    if (r['status'] != 'Cancelled') {
                      genderBySeat['${r['seat']}'] = '${r['gender'] ?? ''}';
                    }
                  }
                }
                if (chosen != null && taken.contains('$chosen')) chosen = null;
                return ListView(padding: const EdgeInsets.all(16), children: [
                  Text('${dateLabel(t)} ${t['time']}  •  ${rm(t['fare'] as num)}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  const Text('Tap a seat to choose it',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  SeatMap(
                    capacity: cap.data!,
                    onTap: (n) {
                      if (!taken.contains('$n')) setState(() => chosen = n);
                    },
                    seatOf: (n) {
                      if (taken.contains('$n')) {
                        final g = genderBySeat['$n'] ?? '';
                        if (g == 'Male') {
                          return const SeatView(color: Color(0xFF1E88E5), textColor: Colors.white, title: 'Taken', sub: 'Male');
                        }
                        if (g == 'Female') {
                          return const SeatView(color: Color(0xFFD81B60), textColor: Colors.white, title: 'Taken', sub: 'Female');
                        }
                        return const SeatView(color: Color(0xFFBDBDBD), title: 'Taken');
                      }
                      if (chosen == n) {
                        return const SeatView(color: kGreen, textColor: Colors.white, title: 'Your pick', border: kGreen);
                      }
                      return const SeatView(color: Colors.white, title: 'Free', border: kGreen);
                    },
                  ),
                  const SizedBox(height: 12),
                  const Legend([
                    (Colors.white, 'Free'),
                    (kGreen, 'Your pick'),
                    (Color(0xFF1E88E5), 'Male'),
                    (Color(0xFFD81B60), 'Female'),
                  ]),
                  const SizedBox(height: 16),
                  Text(chosen == null ? 'No seat chosen' : 'Seat $chosen selected', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: chosen == null || busy ? null : reserve,
                    child: Text(busy ? 'Reserving...' : 'Reserve seat'),
                  ),
                ]);
              },
            ),
          );
        },
      ),
    );
  }
}