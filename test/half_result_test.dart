// The view of one half weighed on its own, as the mapper makes it.
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/core/strings.dart';
import 'package:mizan_alarood/features/analyzer/result/result_mapper.dart';
import 'package:mizan_alarood/features/analyzer/result/result_models.dart';
import 'package:mizan_alarood/features/analyzer/result/result_share.dart';

import 'helpers.dart';

void main() {
  group('the view of a half', () {
    test('the share text names the half and its meter', () {
      final view = analyzeToView(halfLine, '', null, true);
      expect(view.isHalf, isTrue);
      expect(view.halves.single.title, Strings.half);
      final text = shareTextOf(view);
      expect(text, contains('مشطور الرجز'));
      expect(text, contains('${Strings.half}: '));
    });

    test('a verse is mapped as before', () {
      final view = analyzeToView(qifaSadr, qifaAjuz);
      expect(view.isHalf, isFalse);
      expect(view.fit!.role, FitRole.verse);
      expect(view.fit!.title, 'البحر الطويل');
      expect(view.headline, 'الطويل');
    });

    test('the titles of each role', () {
      FitView fit(FitRole role) => FitView(
        meter: 'الطويل',
        form: 'تام',
        arud: 'مفاعلن',
        arudState: null,
        darb: 'مفاعلن',
        darbState: 'مقبوض',
        isMusarra: false,
        alternatives: const [],
        role: role,
      );
      expect(fit(FitRole.either).title, 'شطر من البحر الطويل');
      expect(fit(FitRole.sadr).title, 'صدر من البحر الطويل');
      expect(fit(FitRole.ajuz).title, 'عجز من البحر الطويل');
      expect(fit(FitRole.either).headline, 'شطر · الطويل');
    });
  });

  test('a half is one row, titled الشطر; only a line has a قافية', () {
    final either = analyzeToView(qifaSadr, '', null, true);
    expect(either.halves, hasLength(1));
    expect(either.fit!.role, FitRole.either);
    expect(either.fit!.summary, 'تام${Strings.dot}آخره مفاعلن (قبض)');
    expect(either.qafiya, isNull);
    expect(either.headline, 'شطر · الطويل');

    final line = analyzeToView(halfLine, '', null, true);
    expect(line.fit!.role, FitRole.line);
    expect(line.fit!.title, 'مشطور الرجز');
    expect(line.fit!.summary, '${Strings.darb} صحيح');
    expect(line.fit!.halfOf, contains('الرجز تام'));
    expect(line.qafiya, isNotNull);
    expect(line.headline, 'مشطور الرجز');

    expect(analyzeToView(halfAjuzOnly, '', null, true).fit!.role, FitRole.ajuz);
    expect(analyzeToView(halfSadrOnly, '', null, true).fit!.role, FitRole.sadr);
  });

  test('in the meter asked for, when it scans in it', () {
    // The line of مشطور الرجز is also a half of الكامل, every foot مضمر.
    final view = analyzeToView(halfLine, '', 'الكامل', true);
    expect(view.fit!.meter, 'الكامل');
    expect(view.fit!.role, isNot(FitRole.line));
  });

  test('a broken half: one mismatch, near its meter', () {
    final view = analyzeToView(brokenSadr, '', null, true);
    expect(view.fits, isFalse);
    expect(view.breakInfo!.meter, 'الطويل');
    expect(view.breakInfo!.halfCount, 1);
    expect(view.breakInfo!.mismatches.single.halfTitle, Strings.half);
    expect(view.breakInfo!.isFar, isFalse);
    expect(view.breakInfo!.tied, isEmpty);
    expect(view.headline, AnalysisView.brokenHeadline);
    expect(analyzeToView(halfProse, '', null, true).breakInfo!.isFar, isTrue);
  });

  test('a broken half as near to several meters: the others are listed', () {
    final view = analyzeToView(tiedHalf, '', null, true);
    // The most common of them first, and the break where the half leaves
    // it.
    expect(view.breakInfo!.meter, 'الطويل');
    expect(view.breakInfo!.tied, ['الكامل', 'الرجز']);
    expect(view.breakInfo!.tiedLine, '${Strings.mayAlsoBe}: الكامل، الرجز');
    expect(view.breakInfo!.mismatches.single.word, 'تُوِّدِ');
    // Three named at most.
    final many = analyzeToView(manyTiedHalf, '', null, true).breakInfo!;
    expect(many.meter, 'الطويل');
    expect(many.tied, hasLength(8));
    expect(
      many.tiedLine,
      '${Strings.mayAlsoBe}: الكامل، البسيط، الخفيف ${Strings.andOthers}',
    );
    expect(
      analyzeToView(brokenSadr, '', null, true).breakInfo!.tiedLine,
      isNull,
    );
    // A verse lists none.
    final verse = analyzeToView(wordErrorSadr, qifaAjuz);
    expect(verse.breakInfo!.tied, isEmpty);
  });
}
