import 'package:flutter/material.dart';

import '../theme.dart';

class SeatView {
  final Color color;
  final Color textColor;
  final Color? border;
  final String title;
  final String sub;
  const SeatView({required this.color, this.textColor = Colors.black87, this.border, this.title = '', this.sub = ''});
}

/// Top-down car: driver + seat 1 in front, then rows of 3.
class SeatMap extends StatelessWidget {
  final int capacity;
  final SeatView Function(int seat) seatOf;
  final void Function(int seat)? onTap;
  const SeatMap({super.key, required this.capacity, required this.seatOf, this.onTap});

  Widget _seat(int n) {
    final v = seatOf(n);
    Widget line(String s, double size, {bool bold = false}) => Text(s,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: size, color: v.textColor, fontWeight: bold ? FontWeight.bold : FontWeight.normal));
    return GestureDetector(
      onTap: onTap == null ? null : () => onTap!(n),
      child: Container(
        width: 88,
        height: 88,
        margin: const EdgeInsets.all(3),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: v.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: v.border ?? Colors.black26, width: v.border == null ? 1 : 2),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.event_seat, size: 18, color: v.textColor),
          line('Seat $n', 11, bold: true),
          if (v.title.isNotEmpty) line(v.title, 11),
          if (v.sub.isNotEmpty) line(v.sub, 10),
        ]),
      ),
    );
  }

  Widget _driver() => Container(
        width: 88,
        height: 88,
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: const Color(0xFFECEFF1), borderRadius: BorderRadius.circular(12)),
        child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.drive_eta, size: 20, color: Colors.black54),
          Text('Driver', style: TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final rest = [for (var i = 2; i <= capacity; i++) i];
    final rows = <Widget>[
      Row(mainAxisSize: MainAxisSize.min, children: [_driver(), _seat(1)]),
      for (var i = 0; i < rest.length; i += 3)
        Row(mainAxisSize: MainAxisSize.min, children: [for (final n in rest.skip(i).take(3)) _seat(n)]),
    ];
    return Center(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: kGreen, width: 2),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('FRONT', style: TextStyle(fontSize: 11, letterSpacing: 3, color: Colors.black45)),
          const SizedBox(height: 4),
          ...rows,
        ]),
      ),
    );
  }
}

class Legend extends StatelessWidget {
  final List<(Color, String)> items;
  const Legend(this.items, {super.key});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 14,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        children: [
          for (final (c, l) in items)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3), border: Border.all(color: Colors.black38)),
              ),
              const SizedBox(width: 5),
              Text(l, style: const TextStyle(fontSize: 12)),
            ]),
        ],
      );
}
