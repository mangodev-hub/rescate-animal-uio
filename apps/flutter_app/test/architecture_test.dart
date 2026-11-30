import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Regla de dependencias de Clean Architecture:
///   presentation → domain ← data
/// El dominio es Dart puro y no conoce a las capas externas.
void main() {
  List<(String, String)> importsIn(String root) {
    final dir = Directory(root);
    if (!dir.existsSync()) return const [];
    return [
      for (final file
          in dir
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart')))
        for (final line in file.readAsLinesSync().where(
          (l) => l.startsWith('import '),
        ))
          (file.path, line),
    ];
  }

  final domainImports = [
    for (final feature in Directory(
      'lib/features',
    ).listSync().whereType<Directory>())
      ...importsIn('${feature.path}/domain'),
    ...importsIn('lib/core/domain'),
  ];

  test('el dominio no depende de Flutter ni de paquetes externos', () {
    final offending = domainImports
        .where((i) => i.$2.contains('package:'))
        .toList();
    expect(offending, isEmpty, reason: offending.join('\n'));
  });

  test('el dominio no depende de data ni de presentation', () {
    final offending = domainImports
        .where(
          (i) => i.$2.contains('/data/') || i.$2.contains('/presentation/'),
        )
        .toList();
    expect(offending, isEmpty, reason: offending.join('\n'));
  });

  test('presentation no depende directamente de data', () {
    final offending = [
      for (final feature in Directory(
        'lib/features',
      ).listSync().whereType<Directory>())
        ...importsIn('${feature.path}/presentation'),
    ].where((i) => i.$2.contains('/data/')).toList();
    expect(offending, isEmpty, reason: offending.join('\n'));
  });
}
