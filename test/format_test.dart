import 'package:flutter_test/flutter_test.dart';
import 'package:magpie_pulse/core/app_settings.dart';
import 'package:magpie_pulse/core/format.dart';

void main() {
  test('server address is normalized', () {
    expect(AppSettings.normalizeServer('192.168.1.8:8100'), 'http://192.168.1.8:8100');
    expect(AppSettings.normalizeServer(' http://192.168.1.8:8100/ '), 'http://192.168.1.8:8100');
    expect(AppSettings.normalizeServer('810019http://192.168.1.8:8100'),
        'http://192.168.1.8:8100');
    expect(AppSettings.normalizeServer(''), '');
  });

  test('compact numbers read well', () {
    expect(compactNum(0), '0');
    expect(compactNum(999), '999');
    expect(compactNum(1725), '1725');
    expect(compactNum(12862), '1.3万');
    expect(compactNum(3456789), '3.46M');
  });

  test('cost formatting', () {
    expect(fmtCost(2.084), r'$2.08');
    expect(fmtCost(23.4), r'$23.4');
    expect(fmtCost(234), r'$234');
  });

  test('durations', () {
    expect(fmtMs(842), '842ms');
    expect(fmtMs(1530), '1.5s');
    expect(fmtMs(null), '—');
  });
}