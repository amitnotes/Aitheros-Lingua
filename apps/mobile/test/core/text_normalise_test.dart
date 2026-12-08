import 'package:aitheros_lingua/core/text_normalise.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('answers are trimmed and spaces collapsed', () {
    expect(normaliseAnswer('  je   suis ', caseInsensitive: false), 'je suis');
  });

  test('case folding happens only when the task allows it', () {
    expect(normaliseAnswer('Suis', caseInsensitive: true), 'suis');
    expect(normaliseAnswer('Suis', caseInsensitive: false), 'Suis');
  });

  test('accents are preserved in assessed answers', () {
    expect(normaliseAnswer('pere', caseInsensitive: true), isNot(normaliseAnswer('père', caseInsensitive: true)));
  });

  test('search key drops accents and case for discovery only', () {
    expect(searchKey('Père'), 'pere');
    expect(searchKey('CAFÉ'), 'cafe');
    expect(searchKey("s’il"), "s'il");
  });
}
