// ignore_for_file: avoid_print
import 'package:magpie_pulse/data/api.dart';

Future<void> main(List<String> args) async {
  final key = args.isNotEmpty ? args[0] : '';
  if (key.isEmpty) {
    print('need key');
    return;
  }
  // Primary is a closed port; the client should fall through to the backup.
  final api = MagpieApi(
    ['http://127.0.0.1:59999', 'http://127.0.0.1:3425'],
    key,
  );
  try {
    final t = await api.today();
    print('ok calls=${t.calls} onBackup=${api.onBackup} active=${api.activeServer}');
    final back = await api.probePrimary();
    print('probePrimary=$back onBackup=${api.onBackup} active=${api.activeServer}');
  } catch (e) {
    print('FAILED: $e');
  } finally {
    api.close();
  }
}
