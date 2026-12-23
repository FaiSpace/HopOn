import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme.dart';
import 'pass.dart';

class WalletScreen extends StatelessWidget {
  final String? resId;
  const WalletScreen({super.key, this.resId});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Wallet')),
        body: StreamBuilder(
          stream: Api.userStream(),
          builder: (c, u) {
            final bal = ((u.data?.snapshot.child('wallet').value ?? 0) as num).toDouble();
            return ListView(padding: const EdgeInsets.all(16), children: [
              const Text('Your Balance'),
              Text(rm(bal), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: kGreen)),
              const SizedBox(height: 12),
              if (resId == null)
                const Card(color: Colors.white, child: Padding(padding: EdgeInsets.all(14), child: Text('No booking selected')))
              else
                StreamBuilder(
                  stream: Api.reservation(resId!),
                  builder: (c, r) {
                    if (!r.hasData || r.data!.snapshot.value == null) return const SizedBox();
                    final res = Map<String, dynamic>.from(r.data!.snapshot.value as Map);
                    final status = res['status'];
                    return Card(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${res['from']} → ${res['to']}  (${res['time']})'),
                          Text('Seat ${res['seat']}  •  Fare due: ${rm(res['fare'] as num)}  •  $status'),
                          const SizedBox(height: 12),
                          if (status == 'Pending')
                            FilledButton(
                              onPressed: () async {
                                final err = await Api.pay(resId!);
                                if (!context.mounted) return;
                                if (err != null) return toast(context, err);
                                Navigator.pushReplacement(
                                    context, MaterialPageRoute(builder: (_) => PassScreen(resId: resId!)));
                              },
                              child: const Text('Pay Now'),
                            ),
                          if (status == 'Pending' || status == 'Paid') ...[
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: () async {
                                final err = await Api.cancel(resId!);
                                if (!context.mounted) return;
                                toast(context, err ?? 'Booking cancelled');
                              },
                              child: Text(status == 'Paid' ? 'Cancel booking (refund)' : 'Cancel booking'),
                            ),
                          ],
                        ]),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 16),
              const Text('Top up (test money only)'),
              const SizedBox(height: 8),
              Row(children: [
                for (final a in [10, 20, 50])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilledButton(onPressed: () => Api.topUp(a), child: Text('+ RM$a')),
                    ),
                  ),
              ]),
            ]);
          },
        ),
      );
}
