import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/api.dart';
import '../services/utils.dart';
import '../theme.dart';

class PassScreen extends StatefulWidget {
  final String resId;
  const PassScreen({super.key, required this.resId});
  @override
  State<PassScreen> createState() => _PassScreenState();
}

class _PassScreenState extends State<PassScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Boarding Pass')),
        body: StreamBuilder(
          stream: Api.reservation(widget.resId),
          builder: (c, s) {
            if (!s.hasData || s.data!.snapshot.value == null) return const Center(child: Text('No pass found'));
            final r = Map<String, dynamic>.from(s.data!.snapshot.value as Map);
            final status = r['status'] as String;
            final secret = '${r['token']}';
            return ListView(padding: const EdgeInsets.all(20), children: [
              Text('${r['from']} → ${r['to']}',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text('${dateLabel(r)} ${r['time']}  •  Seat ${r['seat']}', textAlign: TextAlign.center),
              const SizedBox(height: 20),
              if (status == 'Paid' && secret.isNotEmpty) ..._qr(widget.resId, secret)
              else
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: status == 'Missed' ? const Color(0xFFFBE4E2) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: status == 'Missed' ? const Color(0xFFD32F2F) : Colors.black12),
                    ),
                    child: Text(
                      status == 'Boarded'
                          ? 'This pass has already been used'
                          : status == 'Missed'
                              ? 'Car has already departed.\nThis pass is expired and cannot be used.'
                              : status == 'Pending'
                                  ? 'Payment not confirmed yet'
                                  : 'Booking $status',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: status == 'Missed' ? FontWeight.bold : FontWeight.normal,
                        color: status == 'Missed' ? const Color(0xFFD32F2F) : Colors.black87,
                      ),
                    ),
                  ),
                ),
            ]);
          },
        ),
      );

  List<Widget> _qr(String resId, String secret) {
    final code = passCode(secret, bucketNow());
    final left = secondsLeft();
    return [
      Center(child: QrImageView(data: 'HOP:$resId:$code', size: 240, backgroundColor: Colors.white)),
      const SizedBox(height: 12),
      Text('${code.substring(0, 3)} ${code.substring(3)}',
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, letterSpacing: 4, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: left / (kBucketMs / 1000), color: kGreen),
      const SizedBox(height: 6),
      Text('Code refreshes in ${left ~/ 60}:${two(left % 60)}', textAlign: TextAlign.center),
      const Text('Show this QR (or read the code) to the driver', textAlign: TextAlign.center),
    ];
  }
}