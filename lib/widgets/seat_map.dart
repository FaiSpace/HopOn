import 'package:flutter/material.dart';

import '../theme.dart';

class SeatView {
  final Color color;
  final Color textColor;
  final Color? border;
  final String title;
  final String sub;
  const SeatView({
    required this.color,
    this.textColor = Colors.black87,
    this.border,
    this.title = '',
    this.sub = '',
  });
}

/// Top-down car (Malaysia Right-Hand Drive): Seat 1 on left, Driver on right, then rows of 3.
class SeatMap extends StatelessWidget {
  final int capacity;
  final SeatView Function(int seat) seatOf;
  final void Function(int seat)? onTap;
  const SeatMap({super.key, required this.capacity, required this.seatOf, this.onTap});

  Widget _seat(int n) {
    final v = seatOf(n);
    Widget line(String s, double size, {bool bold = false}) => Text(
          s,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: size,
            color: v.textColor,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          ),
        );
    return GestureDetector(
      onTap: onTap == null ? null : () => onTap!(n),
      child: Container(
        width: 82,
        height: 82,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: v.color,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18), bottom: Radius.circular(10)),
          border: Border.all(color: v.border ?? Colors.black26, width: v.border == null ? 1.2 : 2),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 3, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // subtle headrest accent
            Container(
              width: 34,
              height: 5,
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                color: v.textColor.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Icon(Icons.event_seat, size: 17, color: v.textColor),
            line('Seat $n', 11, bold: true),
            if (v.title.isNotEmpty) line(v.title, 10),
            if (v.sub.isNotEmpty) line(v.sub, 9.5, bold: true),
          ],
        ),
      ),
    );
  }

  Widget _driver() => Container(
        width: 82,
        height: 82,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE3EAE7),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18), bottom: Radius.circular(10)),
          border: Border.all(color: Colors.black26, width: 1.2),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.radio_button_checked, size: 22, color: kGreen), // steering wheel look
            SizedBox(height: 3),
            Text('Driver', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54)),
            Text('(RHD)', style: TextStyle(fontSize: 9, color: Colors.black45)),
          ],
        ),
      );

  Widget _mirror({required bool left}) => Container(
        width: 14,
        height: 34,
        margin: const EdgeInsets.only(top: 72),
        decoration: BoxDecoration(
          color: kGreen,
          borderRadius: BorderRadius.horizontal(
            left: Radius.circular(left ? 10 : 2),
            right: Radius.circular(left ? 2 : 10),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final rest = [for (var i = 2; i <= capacity; i++) i];
    final rows = <Widget>[
      // Front row: Passenger seat 1 (left) | aisle | Driver (right)
      Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _seat(1),
          const SizedBox(width: 24),
          _driver(),
        ],
      ),
      const SizedBox(height: 10),
      // Rear rows (up to 3 seats across)
      for (var i = 0; i < rest.length; i += 3)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [for (final n in rest.skip(i).take(3)) _seat(n)],
          ),
        ),
    ];

    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _mirror(left: true),
          Container(
            width: 300,
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FBFA),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(64),
                topRight: Radius.circular(64),
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
              border: Border.all(color: kGreen, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Windshield accent
                Container(
                  width: 170,
                  height: 22,
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: kGreen.withValues(alpha: 0.14),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(36),
                      bottom: Radius.circular(10),
                    ),
                    border: Border.all(color: kGreen.withValues(alpha: 0.45)),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'FRONT',
                    style: TextStyle(fontSize: 10, letterSpacing: 3, fontWeight: FontWeight.bold, color: kGreen),
                  ),
                ),
                const SizedBox(height: 6),
                ...rows,
                const SizedBox(height: 10),
                // Rear window accent
                Container(
                  width: 140,
                  height: 10,
                  decoration: BoxDecoration(
                    color: kGreen.withValues(alpha: 0.12),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                      bottom: Radius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _mirror(left: false),
        ],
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
                decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: Colors.black38),
                ),
              ),
              const SizedBox(width: 5),
              Text(l, style: const TextStyle(fontSize: 12)),
            ]),
        ],
      );
}