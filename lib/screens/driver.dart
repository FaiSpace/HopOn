import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/api.dart';
import '../services/utils.dart';
import '../theme.dart';
import '../widgets/seat_map.dart';

const _red = Color(0xFFE53935); // boarded / occupied
const _paid = Color(0xFF43A047); // paid, seat reserved
const _held = Color(0xFFFFB300); // reserved but not paid yet
const _free = Color(0xFFECEFF1);

class DriverHome extends StatelessWidget {
  const DriverHome({super.key});

  /// Today's trips in order, with the free gaps between them (good for lunch).
  List<Widget> _schedule(List<Map<String, dynamic>> day) {
    final out = <Widget>[];
    for (var i = 0; i < day.length; i++) {
      final s = tripStart(day[i]);
      final e = s.add(const Duration(minutes: kTripMinutes));
      out.add(ListTile(
        dense: true,
        leading: const Icon(Icons.directions_car),
        title: Text('${hhmm(s)}–${hhmm(e)}   ${day[i]['from']} → ${day[i]['to']}'),
      ));
      if (i + 1 < day.length) {
        final next = tripStart(day[i + 1]);
        final gap = next.difference(e).inMinutes;
        if (gap >= 20) {
          out.add(ListTile(
            dense: true,
            leading: const Icon(Icons.restaurant, color: kGreen),
            title: Text('Free ${hhmm(e)}–${hhmm(next)}  (${fmtMinutes(gap)})',
                style: const TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
          ));
        }
      }
    }
    return out;
  }

  Widget _tile(BuildContext context, Map<String, dynamic> t, Map<String, Map<String, dynamic>> cars) {
    final past = isPast(t);
    final car = cars[t['plate']];
    return Opacity(
      opacity: past ? 0.6 : 1,
      child: Card(
        color: Colors.white,
        child: ListTile(
          title: Text('${dateLabel(t)} ${t['time']}   ${t['from']} → ${t['to']}'),
          subtitle: Text('${car?['model'] ?? ''} • ${t['plate']}${past ? '  •  Past, view only' : ''}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => ManifestScreen(trip: t, car: car))),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Driver'),
          actions: [TextButton(onPressed: Api.logout, child: const Text('Log out', style: TextStyle(color: Colors.white)))],
        ),
        body: StreamBuilder(
          stream: Api.tripsStream(),
          builder: (c, ts) => StreamBuilder(
            stream: Api.vehiclesStream(),
            builder: (c, vs) => StreamBuilder(
              stream: Api.allReservations(),
              builder: (c, rs) {
                if (!ts.hasData || !vs.hasData || !rs.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final cars = {for (final v in Api.rows(vs.data!.snapshot)) v['id'] as String: v};
                final mine = Api.rows(ts.data!.snapshot)
                    .where((t) => t['driverId'] == Api.driverId && t['status'] == 'Scheduled' && t['date'] != null)
                    .toList()
                  ..sort((a, b) => tripStart(a).compareTo(tripStart(b)));
                final ids = mine.map((t) => t['id']).toSet();
                final sold = Api.rows(rs.data!.snapshot)
                    .where((r) => ids.contains(r['tripId']) && (r['status'] == 'Paid' || r['status'] == 'Boarded'))
                    .toList();
                double sum(Iterable<Map<String, dynamic>> l) =>
                    l.fold<double>(0, (s, r) => s + ((r['fare'] ?? 0) as num).toDouble());
                final now = DateTime.now();
                bool isToday(Map t) {
                  final d = tripStart(t);
                  return d.year == now.year && d.month == now.month && d.day == now.day;
                }

                final todayTrips = mine.where(isToday).toList();
                final todayIds = todayTrips.map((t) => t['id']).toSet();
                final todaySold = sold.where((r) => todayIds.contains(r['tripId'])).toList();
                final upcoming = mine.where((t) => !isPast(t)).toList();
                final past = mine.where(isPast).toList().reversed.toList();
                final next = upcoming.isEmpty ? null : upcoming.first;
                final nextCar = next == null ? null : cars['${next['plate']}'];

                return ListView(padding: const EdgeInsets.all(16), children: [
                  Text('Hello, ${Api.driverId}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(Icons.directions_car, color: kGreen),
                      title: Text(next == null ? 'No upcoming trips' : '${nextCar?['model'] ?? 'Car'}  •  ${next['plate']}'),
                      subtitle: Text(next == null
                          ? 'Nothing assigned yet'
                          : 'Your car for the next trip (${dateLabel(next)} ${next['time']})  •  ${nextCar?['capacity'] ?? '?'} seats'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text('All time', style: TextStyle(fontWeight: FontWeight.bold)),
                  Row(children: [
                    StatCard('${mine.length}', 'Total trips'),
                    StatCard(rm(sum(sold)), 'Total income'),
                    StatCard('${sold.length}', 'Total customers'),
                  ]),
                  const Text('Today', style: TextStyle(fontWeight: FontWeight.bold)),
                  Row(children: [
                    StatCard('${todayTrips.length}', 'Trips'),
                    StatCard(rm(sum(todaySold)), 'Income'),
                    StatCard('${todaySold.length}', 'Customers'),
                  ]),
                  const SizedBox(height: 8),
                  const Text("Today's schedule and free time", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Card(
                    color: Colors.white,
                    child: todayTrips.isEmpty
                        ? const Padding(padding: EdgeInsets.all(14), child: Text('No trips today. You are free all day.'))
                        : Column(children: _schedule(todayTrips)),
                  ),
                  const SizedBox(height: 8),
                  const Text('Upcoming trips', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  if (upcoming.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('None')),
                  for (final t in upcoming) _tile(context, t, cars),
                  const SizedBox(height: 8),
                  const Text('Past trips (history)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  if (past.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('None')),
                  for (final t in past) _tile(context, t, cars),
                ]);
              },
            ),
          ),
        ),
      );
}

class ManifestScreen extends StatefulWidget {
  final Map<String, dynamic> trip;
  final Map<String, dynamic>? car;
  const ManifestScreen({super.key, required this.trip, this.car});
  @override
  State<ManifestScreen> createState() => _ManifestScreenState();
}

class _ManifestScreenState extends State<ManifestScreen> {
  final code = TextEditingController();
  String msg = '';
  bool ok = false;

  Future<void> verify(String value) async {
    final (good, text) = await Api.verify(widget.trip, value);
    if (!mounted) return;
    setState(() {
      ok = good;
      msg = text;
    });
    if (good) code.clear();
  }

  Future<void> scan() async {
    final value = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScanScreen()));
    if (value != null) await verify(value);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.trip;
    final past = isPast(t);
    final cap = (widget.car?['capacity'] as num?)?.toInt() ?? 4;
    return Scaffold(
      appBar: AppBar(title: Text('${t['from']} → ${t['to']}')),
      body: StreamBuilder(
        stream: Api.manifest(t['id']),
        builder: (c, s) {
          final list = (s.hasData ? Api.rows(s.data!.snapshot) : <Map<String, dynamic>>[])
              .where((r) => r['status'] != 'Cancelled')
              .toList()
            ..sort((a, b) => ((a['seat'] ?? 0) as num).compareTo((b['seat'] ?? 0) as num));
          final bySeat = {for (final r in list) (r['seat'] as num).toInt(): r};
          final boarded = list.where((r) => r['status'] == 'Boarded').length;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.directions_car, color: kGreen),
                title: Text('${widget.car?['model'] ?? 'Car'}  •  ${t['plate']}'),
                subtitle: Text('${dateLabel(t)} ${t['time']}  •  $cap passenger seats'),
              ),
            ),
            if (past)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 8),
                color: const Color(0xFFECEFF1),
                child: const Text('Past trip: view only. Boarding is closed.'),
              ),
            Text('Boarded $boarded of ${list.length} booked',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SeatMap(
              capacity: cap,
              seatOf: (n) {
                final r = bySeat[n];
                if (r == null) return const SeatView(color: _free, title: 'Free');
                final st = r['status'];
                final name = '${r['name'] ?? ''}'.split(' ').first;
                final g = '${r['gender'] ?? ''}';
                if (st == 'Boarded') return SeatView(color: _red, textColor: Colors.white, title: name, sub: g);
                if (st == 'Paid') return SeatView(color: _paid, textColor: Colors.white, title: name, sub: g);
                return SeatView(color: _held, title: name, sub: g);
              },
            ),
            const SizedBox(height: 10),
            const Legend([(_paid, 'Paid'), (_red, 'Boarded'), (_held, 'Not paid yet'), (_free, 'Free')]),
            const SizedBox(height: 12),
            const Text('Passengers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (list.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('No bookings')),
            for (final r in list)
              Card(
                color: Colors.white,
                child: ListTile(
                  leading: CircleAvatar(child: Text('${r['seat']}')),
                  title: Text('${r['name']}'),
                  subtitle: Text('${r['gender'] ?? '-'}  •  ${r['status']}'),
                  trailing: r['status'] == 'Boarded' ? const Icon(Icons.check_circle, color: _red) : null,
                ),
              ),
            if (!past) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: code, keyboardType: TextInputType.number, decoration: deco('Pass code', hint: '6 digits'))),
                const SizedBox(width: 8),
                SizedBox(width: 110, child: FilledButton(onPressed: () => verify(code.text), child: const Text('Verify'))),
              ]),
              const SizedBox(height: 8),
              FilledButton(onPressed: scan, child: const Text('Scan QR pass')),
              if (msg.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  color: ok ? const Color(0xFFDDF1EA) : const Color(0xFFFBE4E2),
                  child: Text(msg),
                ),
            ],
          ]);
        },
      ),
    );
  }
}

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool done = false;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Scan QR pass')),
        body: MobileScanner(
          onDetect: (capture) {
            if (done || capture.barcodes.isEmpty) return;
            final v = capture.barcodes.first.rawValue;
            if (v == null) return;
            done = true;
            Navigator.pop(context, v);
          },
        ),
      );
}
