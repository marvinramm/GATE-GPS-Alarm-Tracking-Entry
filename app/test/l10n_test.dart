import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gate/l10n/app_localizations.dart';
import 'package:gate/widgets/language.dart';
import 'package:material_ui/material_ui.dart' show Locale;

Map<String, dynamic> _arb(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Set<String> _keys(Map<String, dynamic> arb) =>
    arb.keys.where((k) => !k.startsWith('@')).toSet();

void main() {
  final en = _arb('lib/l10n/app_en.arb');
  final files = Directory('lib/l10n')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.arb'))
      .toList();

  test('every ARB has the key set of app_en.arb', () {
    expect(files.length, greaterThanOrEqualTo(7));
    for (final f in files) {
      expect(_keys(_arb(f.path)), _keys(en), reason: f.path);
    }
  });

  test('placeholders are kept in every translation', () {
    for (final f in files) {
      final arb = _arb(f.path);
      for (final key in _keys(en)) {
        final meta = en['@$key'];
        if (meta is! Map || meta['placeholders'] is! Map) continue;
        for (final p in (meta['placeholders'] as Map).keys) {
          expect(
            (arb[key] as String).contains('{$p'),
            isTrue,
            reason: '${f.path}: $key lacks {$p}',
          );
        }
      }
    }
  });

  test('picker offers every supported language', () {
    expect(
      appLanguages.map((e) => e.$1).toSet(),
      AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet(),
    );
  });

  test('Polish plural forms', () async {
    final pl = await AppLocalizations.delegate.load(const Locale('pl'));
    expect(pl.logLineCount(1), '1 wiersz, na żywo');
    expect(pl.logLineCount(3), '3 wiersze, na żywo');
    expect(pl.logLineCount(5), '5 wierszy, na żywo');
    expect(pl.logLineCount(22), '22 wiersze, na żywo');
  });
}
