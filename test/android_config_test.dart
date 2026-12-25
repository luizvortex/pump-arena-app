import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// O que só o lado Android do app garante, conferido pelos arquivos.
void main() {
  const main = 'android/app/src/main';
  String read(String path) => File('$main/$path').readAsStringSync();

  test('a versão de loja guarda o ícone dos lembretes', () {
    final code = File(
      'lib/features/reminders/data/device_reminders.dart',
    ).readAsStringSync();
    final icon = RegExp(
      r"AndroidInitializationSettings\('(\w+)'\)",
    ).firstMatch(code)![1];
    expect(File('$main/res/drawable/$icon.xml').existsSync(), isTrue);
    expect(read('res/raw/keep.xml'), contains('tools:keep="@drawable/$icon"'));
  });

  test('peso, altura e idade não saem do aparelho nas cópias do Android', () {
    final manifest = read('AndroidManifest.xml');
    expect(manifest, contains('android:allowBackup="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    final rules = read('res/xml/data_extraction_rules.xml');
    for (final part in ['cloud-backup', 'device-transfer']) {
      final body = RegExp(
        '<$part>(.*?)</$part>',
        dotAll: true,
      ).firstMatch(rules)![1]!;
      expect(body, isNot(contains('<include')));
      // As preferências do app ficam em "file"; as de alguns plugins, em
      // "sharedpref".
      for (final domain in ['root', 'file', 'database', 'sharedpref']) {
        expect(
          body,
          contains('<exclude domain="$domain" path="." />'),
          reason: part,
        );
      }
    }
  });
}
