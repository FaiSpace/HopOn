import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'utils.dart';

/// All Firebase logic lives here so screens stay simple.
class Api {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseDatabase.instance;

  static DatabaseReference ref(String path) => _db.ref(path);
  static String get uid => _auth.currentUser!.uid;
  static String get email => _auth.currentUser!.email ?? '';

  /// Turns a list node into a list of maps, adding the key as 'id'.
  static List<Map<String, dynamic>> rows(DataSnapshot s) {
    final out = <Map<String, dynamic>>[];
    for (final c in s.children) {
      if (c.value is! Map) continue;
      final m = Map<String, dynamic>.from(c.value as Map);
      m['id'] = c.key;
      out.add(m);
    }
    return out;
  }

  // ---------- Auth ----------
  static Future<void> register(String name, String email, String pw, String gender) async {
    final c = await _auth.createUserWithEmailAndPassword(email: email, password: pw);
    await ref('users/${c.user!.uid}')
        .set({'name': name, 'email': email, 'role': 'passenger', 'gender': gender, 'wallet': 0});
  }

  static Future<void> login(String email, String pw) async {
    final c = await _auth.signInWithEmailAndPassword(email: email, password: pw);
    final u = ref('users/${c.user!.uid}');
    final snap = await u.get();
    if (email.endsWith('@hopon.my')) {
      final id = email.split('@').first;
      if (id != 'admin') {
        // Drivers must exist (and be Active) in the admin's driver list.
        final d = await ref('drivers/$id').get();
        if (!d.exists || d.child('status').value != 'Active') {
          await _auth.signOut();
          throw 'This driver account is not active. Please contact the admin.';
        }
        if (!snap.exists) {
          await u.set({'name': d.child('name').value ?? id, 'email': email, 'role': 'driver', 'wallet': 0});
        }
      }
    } else if (!snap.exists) {
      await _auth.signOut();
      throw 'This account has been removed by the admin.';
    }
  }

  static Future<void> logout() => _auth.signOut();

  static Stream<DatabaseEvent> userStream() => ref('users/$uid').onValue;

  static Future<void> updateProfile(String name, String gender) =>
      ref('users/$uid').update({'name': name, 'gender': gender});

  // ---------- Shared streams ----------
  static Stream<DatabaseEvent> tripsStream() => ref('trips').onValue;
  static Stream<DatabaseEvent> vehiclesStream() => ref('vehicles').onValue;
  static Stream<DatabaseEvent> allSeatsStream() => ref('tripSeats').onValue;
  static Stream<DatabaseEvent> seatsStream(String tripId) => ref('tripSeats/$tripId').onValue;
  static Stream<DatabaseEvent> allReservations() => ref('reservations').onValue;

  // ---------- Passenger ----------
  static Stream<DatabaseEvent> myReservations() =>
      ref('reservations').orderByChild('uid').equalTo(uid).onValue;
  static Stream<DatabaseEvent> reservation(String id) => ref('reservations/$id').onValue;

  static Future<int> capacityOf(String plate) async {
    final s = await ref('vehicles/$plate/capacity').get();
    return (s.value as num?)?.toInt() ?? 4;
  }

  /// Returns null on success, or an error message.
  static Future<String?> reserve(String tripId, Map trip, int seat) async {
    if (isPast(trip)) return 'This trip has already departed';
    final status = await ref('trips/$tripId/status').get();
    if (status.value != 'Scheduled') return 'This trip is no longer available';
    final u = await ref('users/$uid').get();
    final gender = '${u.child('gender').value ?? ''}';
    if (gender.isEmpty) return 'Please set your gender in Profile first';

    final mine = await ref('reservations').orderByChild('uid').equalTo(uid).get();
    for (final r in rows(mine)) {
      if (r['tripId'] == tripId && r['status'] != 'Cancelled') return 'You already hold a seat on this trip';
    }
    final resRef = ref('reservations').push();
    // The transaction makes sure two people can never take the same seat.
    final t = await ref('tripSeats/$tripId/$seat').runTransaction((cur) {
      if (cur != null) return Transaction.abort();
      return Transaction.success(resRef.key);
    });
    if (!t.committed) return 'Seat taken';
    await resRef.set({
      'uid': uid,
      'name': u.child('name').value ?? '',
      'gender': gender,
      'tripId': tripId,
      'from': trip['from'],
      'to': trip['to'],
      'date': trip['date'],
      'time': trip['time'],
      'seat': seat,
      'fare': trip['fare'],
      'status': 'Pending',
      'token': '',
      'createdAt': ServerValue.timestamp,
    });
    _lastReservationId = resRef.key;
    return null;
  }

  static String? _lastReservationId;
  static String? get lastReservationId => _lastReservationId;

  static Future<void> topUp(num amount) async {
    await ref('users/$uid/wallet')
        .runTransaction((cur) => Transaction.success(((cur ?? 0) as num).toDouble() + amount));
    await ref('walletTx').push().set(
        {'uid': uid, 'type': 'TOPUP', 'amount': amount, 'createdAt': ServerValue.timestamp});
  }

  static Future<String?> pay(String resId) async {
    final snap = await ref('reservations/$resId').get();
    if (!snap.exists) return 'No booking to pay';
    final res = Map<String, dynamic>.from(snap.value as Map);
    if (res['status'] != 'Pending') return 'This booking is not waiting for payment';
    if (isPast(res)) return 'This trip has already departed';
    final fare = (res['fare'] as num).toDouble();
    final t = await ref('users/$uid/wallet').runTransaction((cur) {
      final bal = ((cur ?? 0) as num).toDouble();
      if (bal < fare) return Transaction.abort();
      return Transaction.success(bal - fare);
    });
    if (!t.committed) return 'Balance is too low. Top up first';
    // The secret never leaves the database; the QR shows a code derived from it that changes every 3 minutes.
    await ref('reservations/$resId')
        .update({'status': 'Paid', 'token': _secret(), 'paidAt': ServerValue.timestamp});
    await ref('walletTx').push().set(
        {'uid': uid, 'type': 'PAYMENT', 'amount': fare, 'resId': resId, 'createdAt': ServerValue.timestamp});
    return null;
  }

  static Future<String?> cancel(String resId) async {
    final snap = await ref('reservations/$resId').get();
    if (!snap.exists) return 'No booking to cancel';
    final res = Map<String, dynamic>.from(snap.value as Map);
    final status = res['status'];
    if (status != 'Pending' && status != 'Paid') return 'This booking cannot be cancelled';
    if (isPast(res)) return 'This trip has already departed';
    if (status == 'Paid') {
      final fare = (res['fare'] as num).toDouble();
      await ref('users/$uid/wallet')
          .runTransaction((cur) => Transaction.success(((cur ?? 0) as num).toDouble() + fare));
      await ref('walletTx').push().set(
          {'uid': uid, 'type': 'REFUND', 'amount': fare, 'resId': resId, 'createdAt': ServerValue.timestamp});
    }
    await ref('tripSeats/${res['tripId']}/${res['seat']}').remove();
    await ref('reservations/$resId').update({'status': 'Cancelled', 'token': ''});
    return null;
  }

  // ---------- Driver ----------
  static String get driverId => email.split('@').first;

  static Stream<DatabaseEvent> manifest(String tripId) =>
      ref('reservations').orderByChild('tripId').equalTo(tripId).onValue;

  /// [input] is a scanned "HOP:<bookingId>:<code>" or a typed 6-digit code.
  /// A pass works once: Paid -> Boarded.
  static Future<(bool, String)> verify(Map<String, dynamic> trip, String input) async {
    if (isPast(trip)) return (false, 'This trip has departed. Boarding is closed');
    input = input.trim();
    if (input.isEmpty) return (false, 'Enter or scan a pass code');
    final snap = await ref('reservations').orderByChild('tripId').equalTo(trip['id']).get();
    var list = rows(snap).where((r) => r['status'] == 'Paid' || r['status'] == 'Boarded').toList();
    var code = input.replaceAll(' ', '');
    if (input.startsWith('HOP:')) {
      final p = input.split(':');
      if (p.length != 3) return (false, 'Invalid pass');
      list = list.where((r) => r['id'] == p[1]).toList();
      if (list.isEmpty) return (false, 'This pass is not valid for this trip');
      code = p[2];
    }
    final hit = list.where((r) => codeMatches('${r['token']}', code)).toList();
    if (hit.isEmpty) return (false, 'Invalid or expired code');
    final r = hit.first;
    if (r['status'] == 'Boarded') return (false, 'This pass has already been used');
    final t = await ref('reservations/${r['id']}/status').runTransaction((cur) {
      if (cur != 'Paid') return Transaction.abort();
      return Transaction.success('Boarded');
    });
    if (!t.committed) return (false, 'This pass has already been used');
    await ref('boardings/${r['id']}')
        .set({'verifiedAt': ServerValue.timestamp, 'status': 'Boarded', 'driverId': driverId});
    return (true, 'Boarded: ${r['name']}, seat ${r['seat']}');
  }

  static String _secret() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(12, (_) => chars[r.nextInt(chars.length)]).join();
  }
}
