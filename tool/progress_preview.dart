import 'package:cdl_pro/domain/models/tests_data_model.dart';

/// Read-only migration rehearsal. The source must be the exact original
/// attempt, in its original locale. Never match by position across languages.
({Map<String, String> answersById, int unresolved}) previewProgress({
  required List<Question> original,
  required List<Question> revised,
  required Map<String, String> answersByPrompt,
}) {
  final byPrompt = <String, List<Question>>{};
  final byId = <String, List<Question>>{};
  for (final q in original) {
    (byPrompt[q.question] ??= []).add(q);
  }
  for (final q in revised) {
    (byId[q.id] ??= []).add(q);
  }
  final mapped = <String, String>{};
  final originalIds = <String>{};
  final duplicateIds = <String>{};
  for (final question in original) {
    if (!originalIds.add(question.id)) duplicateIds.add(question.id);
  }
  for (final entry in answersByPrompt.entries) {
    final candidates = byPrompt[entry.key];
    if (candidates == null || candidates.length != 1) continue;
    final old = candidates.single;
    if (old.id.isEmpty || duplicateIds.contains(old.id)) continue;
    final matches = byId[old.id];
    if (matches == null || matches.length != 1) continue;
    final current = matches.single;
    if (old.correctOption != current.correctOption ||
        old.options.length != current.options.length ||
        !old.options.containsKey(entry.value) ||
        old.options.entries.any((o) => current.options[o.key] != o.value)) {
      continue;
    }
    mapped[old.id] = entry.value;
  }
  return (
    answersById: Map<String, String>.unmodifiable(mapped),
    unresolved: answersByPrompt.length - mapped.length,
  );
}
