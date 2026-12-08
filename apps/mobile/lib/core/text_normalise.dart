/// Text helpers for quiz checking and tolerant search.
///
/// Display text always keeps accents. Checking uses trim + case folding only for
/// tasks marked case-insensitive, and keeps accent distinctions for assessed answers.
/// Full Unicode NFC is not implemented in M1 (no normalisation library is pinned yet).
/// All fixture text is stored in NFC form, so comparisons stay consistent for it.
/// Limitation is recorded in docs/M1_ACCEPTANCE.md.
library;

String normaliseAnswer(String input, {required bool caseInsensitive}) {
  final trimmed = input.trim().replaceAll(RegExp(r'\s+'), ' ');
  return caseInsensitive ? trimmed.toLowerCase() : trimmed;
}

/// Tolerant search key: lower-case and accents removed. Used only for discovery.
String searchKey(String input) {
  const from = 'àâäéèêëîïôöùûüçÀÂÄÉÈÊËÎÏÔÖÙÛÜÇœÆ';
  const to = 'aaaeeeeiioouuucAAAEEEEIIOOUUUCoeAE';
  var out = input.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    out = out.replaceAll(from[i].toLowerCase(), to[i].toLowerCase());
  }
  return out.replaceAll('’', "'").trim();
}
