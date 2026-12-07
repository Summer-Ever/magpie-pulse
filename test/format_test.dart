import 'package:flutter_test/flutter_test.dart';
import 'package:magpie_pulse/core/app_settings.dart';
import 'package:magpie_pulse/core/format.dart';
import 'package:magpie_pulse/core/quota_prefs.dart';
import 'package:magpie_pulse/data/models.dart';

void main() {
  test('server address is normalized', () {
    expect(AppSettings.normalizeServer('192.168.1.8:8100'), 'http://192.168.1.8:8100');
    expect(AppSettings.normalizeServer(' http://192.168.1.8:8100/ '), 'http://192.168.1.8:8100');
    expect(AppSettings.normalizeServer('810019http://192.168.1.8:8100'),
        'http://192.168.1.8:8100');
    expect(AppSettings.normalizeServer(''), '');
    // no port typed: the gateway's port is added
    expect(AppSettings.normalizeServer('192.168.1.8'), 'http://192.168.1.8:3425');
    expect(AppSettings.normalizeServer('http://192.168.1.8'), 'http://192.168.1.8:3425');
    // https keeps the standard port (e.g. a Cloudflare tunnel domain)
    expect(AppSettings.normalizeServer('https://magpie.ai77.top'), 'https://magpie.ai77.top');
    expect(AppSettings.normalizeServer('https://magpie.ai77.top/'), 'https://magpie.ai77.top');
  });

  test('compact numbers read well', () {
    expect(compactNum(0), '0');
    expect(compactNum(999), '999');
    expect(compactNum(1000), '1k');
    expect(compactNum(1725), '1.7k');
    expect(compactNum(9999), '10k');
    expect(compactNum(12862), '12.9k');
    expect(compactNum(123456), '123.5k');
    expect(compactNum(999999), '1M');
    expect(compactNum(3456789), '3.46M');
    expect(compactNum(2500000000), '2.5B');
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

  test('quota keys are stable and distinct per account', () {
    final a = QuotaEntry.fromJson({
      'provider': 'workbuddy',
      'name': 'WorkBuddy',
      'user': '159****5595',
      'windows': [],
    });
    final b = QuotaEntry.fromJson({
      'provider': 'workbuddy',
      'name': 'WorkBuddy',
      'user': 'na',
      'windows': [],
    });
    final a2 = QuotaEntry.fromJson({
      'provider': 'workbuddy',
      'name': 'WorkBuddy',
      'user': '159****5595',
      'windows': [
        {'name': 'Credits', 'used': 10, 'amount': 1, 'limit': 10},
      ],
    });
    expect(a.key, a2.key);
    expect(a.key, isNot(b.key));
    expect(a.key, startsWith('q'));
  });

  test('quota prefs apply order, keep new items last, drop hidden', () {
    const prefs = QuotaPrefs(order: ['qb', 'qa'], hidden: {'qc'});
    final items = ['qa', 'qb', 'qc', 'qd'];
    final out = prefs.arrange(items, (e) => e);
    expect(out, ['qb', 'qa', 'qd']);
  });

  test('hiding and restoring keeps order intact', () {
    const prefs = QuotaPrefs(order: ['qa', 'qb', 'qc']);
    final hidden = prefs.withHidden('qb', true);
    expect(hidden.arrange(['qa', 'qb', 'qc'], (e) => e), ['qa', 'qc']);
    final shown = hidden.withHidden('qb', false);
    expect(shown.arrange(['qa', 'qb', 'qc'], (e) => e), ['qa', 'qb', 'qc']);
  });

  test('model breakdown carries provider and account', () {
    final b = Breakdown.fromJson({
      'name': 'deepseek-v4.1-flash',
      'provider': 'workbuddy',
      'host': '159****5595',
      'calls': 670,
    });
    expect(b.provider, 'workbuddy');
    expect(b.account, '159****5595');
    expect(b.calls, 670);
  });

  test('model breakdown tokens can include or exclude cache', () {
    final b = Breakdown.fromJson({
      'name': 'claude-sonnet',
      'provider': 'anthropic',
      'calls': 3,
      'input': 100,
      'output': 20,
      'cache_read': 900,
      'cache_write': 40,
    });
    expect(b.tokensWithoutCache, 120);
    expect(b.cacheTokens, 940);
    expect(b.tokensWithCache, 1060);
  });

  test('account names are readable and fully maskable', () {
    expect(accountName('iam::9ff44a61:user:xiazhen3389'), 'xiazhen3389');
    expect(accountName('natsushin2023@gmail.com'), 'natsushin2023@gmail.com');
    expect(accountName('..'), '');
    expect(accountName(''), '');
    expect(maskAll('xiazhen3389'), '•••••••••••');
    expect(maskAll('用户9916626807').length, '用户9916626807'.length);
    expect(maskAll(''), '');
  });

  test('usage cache tokens stay separate from input', () {
    final u = UsageSummary.fromJson({
      'calls': 1,
      'input': 100,
      'output': 10,
      'cache_read': 900,
      'cache_write': 50,
      'bucket': 'day',
      'series': [],
      'agents': [],
      'models': [],
      'providers': [],
    });
    expect(u.input, 100);
    expect(u.output, 10);
    expect(u.cacheTokens, 950);
    expect(u.bucket, 'day');
  });

  test('period and bucket labels read well', () {
    expect(periodLabel('today'), '今日');
    expect(periodLabel('7d'), '近 7 天');
    expect(periodLabel('30d'), '近 30 天');
    expect(periodLabel('all'), '全部');
    expect(bucketUnit('hour'), '时');
    expect(bucketUnit('day'), '日');
    expect(bucketUnit('week'), '周');
    expect(bucketName('hour'), '小时');
    expect(bucketName('day'), '天');
  });

  test('settings keep a primary and an optional backup endpoint', () {
    const a = AppSettings(server: 'http://192.168.1.8:3425', key: 'k');
    expect(a.servers, ['http://192.168.1.8:3425']);
    const b = AppSettings(
      server: 'http://192.168.1.8:3425',
      backup: 'https://magpie.ai77.top',
      key: 'k',
    );
    expect(b.servers, ['http://192.168.1.8:3425', 'https://magpie.ai77.top']);
    expect(b.ready, isTrue);
  });
}
