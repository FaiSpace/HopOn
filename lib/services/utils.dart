/// Shared helpers: trip times and the rotating pass code.
const kTripMinutes = 45; // assumed trip length, used for the driver's free-time gaps
const kBucketMs = 3 * 60 * 1000; // QR code refreshes every 3 minutes
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

DateTime tripStart(Map t) =>
    DateTime.tryParse('${t['date']} ${t['time']}:00') ?? DateTime.fromMillisecondsSinceEpoch(0);

bool isPast(Map t) => !tripStart(t).isAfter(DateTime.now());

/// Trips more than 2 hours past departure disappear from the passenger list.
bool isHidden(Map t) => DateTime.now().difference(tripStart(t)).inMinutes > 120;

String two(int n) => n.toString().padLeft(2, '0');
String hhmm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
String dateLabel(Map t) {
  final d = tripStart(t);
  return '${d.day} ${_months[d.month - 1]}';
}

String fmtMinutes(int m) => m >= 60 ? '${m ~/ 60}h${m % 60 == 0 ? '' : ' ${m % 60}m'}' : '${m}m';

int bucketNow() => DateTime.now().millisecondsSinceEpoch ~/ kBucketMs;
int secondsLeft() => (kBucketMs - DateTime.now().millisecondsSinceEpoch % kBucketMs) ~/ 1000;

/// 6-digit code that changes every 3 minutes (FNV-1a hash of the booking secret + time bucket).
String passCode(String secret, int bucket) {
  var h = 0x811c9dc5;
  for (final c in '$secret:$bucket'.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return (h % 1000000).toString().padLeft(6, '0');
}

/// Accepts the current code and the previous one (so a code shown just before the switch still works).
bool codeMatches(String secret, String code) {
  final b = bucketNow();
  return code == passCode(secret, b) || code == passCode(secret, b - 1);
}
