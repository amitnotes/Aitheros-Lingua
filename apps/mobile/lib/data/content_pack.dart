import 'dart:convert';

/// Immutable, validated content pack. M1 loads only the bundled DEMO fixture.
class ContentPack {
  ContentPack({
    required this.courseId,
    required this.version,
    required this.status,
    required this.notice,
    required this.lemmas,
    required this.sentences,
    required this.grammar,
    required this.listening,
    required this.exercises,
  });

  final String courseId;
  final String version;
  final String status; // always 'DEMO' for the M1 fixture
  final String notice;
  final List<Lemma> lemmas;
  final List<Sentence> sentences;
  final List<GrammarRule> grammar;
  final List<ListeningItem> listening;
  final List<Exercise> exercises;

  bool get isDemo => status == 'DEMO';

  String get manifestLabel => 'Pack $version ($status)';

  /// Every learnable item id (lemmas and sentences), used by the review scheduler.
  Iterable<String> get itemIds => [
        ...lemmas.map((l) => l.id),
        ...sentences.map((s) => s.id),
      ];

  Lemma? lemmaById(String id) {
    for (final l in lemmas) {
      if (l.id == id) return l;
    }
    return null;
  }

  Sentence? sentenceById(String id) {
    for (final s in sentences) {
      if (s.id == id) return s;
    }
    return null;
  }

  factory ContentPack.fromJsonString(String source) {
    final root = jsonDecode(source) as Map<String, dynamic>;
    final manifest = root['manifest'] as Map<String, dynamic>;
    final pack = ContentPack(
      courseId: manifest['course_id'] as String,
      version: manifest['version'] as String,
      status: manifest['status'] as String,
      notice: root['_notice'] as String? ?? '',
      lemmas: [for (final e in root['lemmas'] as List) Lemma.fromJson(e as Map<String, dynamic>)],
      sentences: [for (final e in root['sentences'] as List) Sentence.fromJson(e as Map<String, dynamic>)],
      grammar: [for (final e in root['grammar'] as List) GrammarRule.fromJson(e as Map<String, dynamic>)],
      listening: [for (final e in root['listening'] as List) ListeningItem.fromJson(e as Map<String, dynamic>)],
      exercises: [for (final e in root['exercises'] as List) Exercise.fromJson(e as Map<String, dynamic>)],
    );
    final problems = pack.validate();
    if (problems.isNotEmpty) {
      throw FormatException('Invalid content pack: ${problems.join('; ')}');
    }
    return pack;
  }

  /// Returns a list of problems. Empty means the pack is internally consistent.
  List<String> validate() {
    final problems = <String>[];
    void unique(Iterable<String> ids, String kind) {
      final seen = <String>{};
      for (final id in ids) {
        if (!seen.add(id)) problems.add('duplicate $kind id $id');
      }
    }

    unique(lemmas.map((l) => l.id), 'lemma');
    unique(sentences.map((s) => s.id), 'sentence');
    unique(grammar.map((g) => g.id), 'grammar');
    unique(listening.map((l) => l.id), 'listening');
    unique(exercises.map((e) => e.id), 'exercise');

    final lemmaIds = lemmas.map((l) => l.id).toSet();
    final sentenceIds = sentences.map((s) => s.id).toSet();
    for (final s in sentences) {
      for (final id in s.lemmaIds) {
        if (!lemmaIds.contains(id)) problems.add('sentence ${s.id} links missing lemma $id');
      }
    }
    for (final g in grammar) {
      for (final id in g.lemmaIds) {
        if (!lemmaIds.contains(id)) problems.add('grammar ${g.id} links missing lemma $id');
      }
      for (final id in g.exampleSentenceIds) {
        if (!sentenceIds.contains(id)) problems.add('grammar ${g.id} links missing sentence $id');
      }
    }
    for (final l in listening) {
      if (!sentenceIds.contains(l.transcriptSentenceId)) {
        problems.add('listening ${l.id} links missing sentence ${l.transcriptSentenceId}');
      }
      if (!l.choices.any((c) => c.id == l.correctChoiceId)) {
        problems.add('listening ${l.id} has no correct choice');
      }
    }
    for (final e in exercises) {
      if (e is McqExercise && !e.options.any((o) => o.id == e.correctOptionId)) {
        problems.add('exercise ${e.id} has no correct option');
      }
    }
    return problems;
  }
}

class Lemma {
  const Lemma({
    required this.id,
    required this.lemma,
    required this.pos,
    required this.gender,
    required this.article,
    required this.level,
    required this.ipa,
    required this.gloss,
    required this.topic,
  });

  final String id;
  final String lemma;
  final String pos;
  final String? gender;
  final String? article;
  final String level;
  final String ipa;
  final String gloss;
  final String topic;

  factory Lemma.fromJson(Map<String, dynamic> j) => Lemma(
        id: j['id'] as String,
        lemma: j['lemma'] as String,
        pos: j['pos'] as String,
        gender: j['gender'] as String?,
        article: j['article'] as String?,
        level: j['level'] as String,
        ipa: j['ipa'] as String,
        gloss: j['gloss'] as String,
        topic: j['topic'] as String,
      );
}

class Sentence {
  const Sentence({
    required this.id,
    required this.target,
    required this.gloss,
    required this.level,
    required this.lemmaIds,
  });

  final String id;
  final String target;
  final String gloss;
  final String level;
  final List<String> lemmaIds;

  factory Sentence.fromJson(Map<String, dynamic> j) => Sentence(
        id: j['id'] as String,
        target: j['target'] as String,
        gloss: j['gloss'] as String,
        level: j['level'] as String,
        lemmaIds: [for (final v in j['lemma_ids'] as List) v as String],
      );
}

class GrammarRule {
  const GrammarRule({
    required this.id,
    required this.title,
    required this.level,
    required this.explanation,
    required this.lemmaIds,
    required this.conjugation,
    required this.exampleSentenceIds,
  });

  final String id;
  final String title;
  final String level;
  final String explanation;
  final List<String> lemmaIds;
  final Map<String, Map<String, String>> conjugation;
  final List<String> exampleSentenceIds;

  factory GrammarRule.fromJson(Map<String, dynamic> j) => GrammarRule(
        id: j['id'] as String,
        title: j['title'] as String,
        level: j['level'] as String,
        explanation: j['explanation'] as String,
        lemmaIds: [for (final v in j['lemma_ids'] as List) v as String],
        conjugation: {
          for (final e in (j['conjugation'] as Map<String, dynamic>).entries)
            e.key: {for (final f in (e.value as Map<String, dynamic>).entries) f.key: f.value as String},
        },
        exampleSentenceIds: [for (final v in j['example_sentence_ids'] as List) v as String],
      );
}

class ListeningChoice {
  const ListeningChoice({required this.id, required this.text});
  final String id;
  final String text;
}

class ListeningItem {
  const ListeningItem({
    required this.id,
    required this.transcriptSentenceId,
    required this.prompt,
    required this.choices,
    required this.correctChoiceId,
    required this.explanation,
  });

  final String id;
  final String transcriptSentenceId;
  final String prompt;
  final List<ListeningChoice> choices;
  final String correctChoiceId;
  final String explanation;

  factory ListeningItem.fromJson(Map<String, dynamic> j) => ListeningItem(
        id: j['id'] as String,
        transcriptSentenceId: j['transcript_sentence_id'] as String,
        prompt: j['prompt'] as String,
        choices: [
          for (final c in j['choices'] as List)
            ListeningChoice(id: (c as Map)['id'] as String, text: c['text'] as String),
        ],
        correctChoiceId: j['correct_choice_id'] as String,
        explanation: j['explanation'] as String,
      );
}

/// Quiz items. MCQ answers are option IDs. Cloze answers are checked with
/// normalisation: trim, collapse spaces, and case fold only when the task allows it.
sealed class Exercise {
  const Exercise({required this.id, required this.prompt, required this.explanation});
  final String id;
  final String prompt;
  final String explanation;

  factory Exercise.fromJson(Map<String, dynamic> j) {
    final type = j['type'] as String;
    if (type == 'mcq') return McqExercise.fromJson(j);
    if (type == 'cloze') return ClozeExercise.fromJson(j);
    throw FormatException('Unknown exercise type $type for ${j['id']}');
  }
}

class McqOption {
  const McqOption({required this.id, required this.text});
  final String id;
  final String text;
}

class McqExercise extends Exercise {
  const McqExercise({
    required super.id,
    required super.prompt,
    required super.explanation,
    required this.options,
    required this.correctOptionId,
  });

  final List<McqOption> options;
  final String correctOptionId;

  factory McqExercise.fromJson(Map<String, dynamic> j) => McqExercise(
        id: j['id'] as String,
        prompt: j['prompt'] as String,
        explanation: j['explanation'] as String,
        options: [for (final o in j['options'] as List) McqOption(id: (o as Map)['id'] as String, text: o['text'] as String)],
        correctOptionId: j['correct_option_id'] as String,
      );
}

class ClozeExercise extends Exercise {
  const ClozeExercise({
    required super.id,
    required super.prompt,
    required super.explanation,
    required this.answer,
    required this.caseInsensitive,
  });

  final String answer;
  final bool caseInsensitive;

  factory ClozeExercise.fromJson(Map<String, dynamic> j) => ClozeExercise(
        id: j['id'] as String,
        prompt: j['prompt'] as String,
        explanation: j['explanation'] as String,
        answer: j['answer'] as String,
        caseInsensitive: j['case_insensitive'] as bool? ?? false,
      );
}
