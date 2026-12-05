// ignore_for_file: avoid_print
import 'package:magpie_pulse/data/api.dart';

Future<void> main(List<String> args) async {
  final key = args.isNotEmpty ? args[0] : '';
  // Primary: a blackholed address on the LAN subnet (times out like Wi-Fi off).
  // Backup: the real public tunnel domain, exactly as typed in settings.
  final api = MagpieApi(
    ['http://10.255.255.1:3425', 'https://magpie.ai77.top'],
    key,
  );
  final sw = Stopwatch()..start();
  try {
    final t = await api.today();
    print('ok calls=${t.calls} onBackup=${api.onBackup} '
        'active=${api.activeServer} took=${sw.elapsedMilliseconds}ms');
  } catch (e) {
    print('FAILED after ${sw.elapsedMilliseconds}ms: $e');
  } finally {
    api.close();
  }
}
