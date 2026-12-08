import 'package:aitheros_lingua/data/content_pack.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

void main() {
  test('DEMO fixture loads and is labelled DEMO', () {
    final pack = loadFixture();
    expect(pack.courseId, 'master-french');
    expect(pack.isDemo, isTrue);
    expect(pack.manifestLabel, contains('DEMO'));
  });

  test('fixture has the M1 minimum: 30 lemmas, 30 sentences, 3 grammar rules, 3 listening items', () {
    final pack = loadFixture();
    expect(pack.lemmas.length, 30);
    expect(pack.sentences.length, 30);
    expect(pack.grammar.length, 3);
    expect(pack.listening.length, 3);
  });

  test('fixture is internally consistent (no dangling links, unique ids)', () {
    expect(loadFixture().validate(), isEmpty);
  });

  test('every lemma and sentence has a unique id used by the scheduler', () {
    final ids = loadFixture().itemIds.toList();
    expect(ids.toSet().length, ids.length);
  });

  test('a dangling lemma link is rejected at load time', () {
    const bad = '''
{"_notice":"x","manifest":{"course_id":"master-french","version":"t","schema":1,"target_locale":"fr-FR","explanation_locale":"en","status":"DEMO","source":"t"},
 "lemmas":[],"sentences":[{"id":"s1","target":"Oui.","gloss":"Yes.","level":"A1","lemma_ids":["missing"]}],
 "grammar":[],"listening":[],"exercises":[]}''';
    expect(() => ContentPack.fromJsonString(bad), throwsFormatException);
  });

  test('an MCQ with a missing correct option is rejected', () {
    const bad = '''
{"_notice":"x","manifest":{"course_id":"master-french","version":"t","schema":1,"target_locale":"fr-FR","explanation_locale":"en","status":"DEMO","source":"t"},
 "lemmas":[],"sentences":[],"grammar":[],"listening":[],
 "exercises":[{"id":"e1","type":"mcq","prompt":"?","options":[{"id":"o1","text":"a"}],"correct_option_id":"o9","explanation":"x"}]}''';
    expect(() => ContentPack.fromJsonString(bad), throwsFormatException);
  });
}
