import 'package:comet_beat/core/licensing/license_obligations.dart';
import 'package:comet_beat/features/library/content_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('catalog credit survives a JSON round trip with its exact terms', () {
    final item = LibraryItem(
      sourceId: 'fixture',
      sourceName: 'Test source',
      id: '1',
      title: 'Test piece',
      composer: 'Test author',
      declaredLicense: 'CC BY-SA 4.0',
      sourceUrl: 'https://example.org/piece',
      downloadUrl: Uri.parse('https://example.org/piece.xml'),
      format: 'musicxml',
    );
    final work = LicensedWork.fromLibraryItem(item);
    final restored = LicensedWork.tryFromJson(work.toJson());
    expect(restored, work);
    expect(restored?.tier, LicenseTier.c);
    expect(restored?.license, item.declaredLicense);
    expect(restored?.creator, item.composer);
    expect(restored?.source, item.sourceName);
    expect(restored?.url, item.sourceUrl);
  });

  test('invalid credit records are ignored and optional fields can be absent',
      () {
    for (final invalid in <Object?>[
      null,
      3,
      {'title': 'No terms'},
      {'title': 'Empty', 'license': '  '},
      {'license': 'CC0'},
    ]) {
      expect(LicensedWork.tryFromJson(invalid), isNull);
    }
    const work = LicensedWork(title: 'Example', license: 'CC0');
    expect(LicensedWork.tryFromJson(work.toJson()), work);
  });
}
