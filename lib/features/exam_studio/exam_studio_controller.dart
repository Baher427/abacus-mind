import 'package:flutter/foundation.dart';

import '../../core/exam/exam_models.dart';
import '../../core/exam/exam_pdf_builder.dart';
import '../../core/exam/exam_question_engine.dart';
import '../../core/exam/exam_question_validator.dart';
import '../../core/exam/exam_storage_repository.dart';

/// Session controller managing the multi-step Exam Sheet Studio wizard,
/// quota allocation, drag-drop reordering, single-question reroll, and PDF export.
class ExamStudioController extends ChangeNotifier {
  ExamStudioController({
    ExamStorageRepository? repository,
    ExamQuestionEngine? engine,
    bool initialArabic = true,
  })  : _repo = repository ?? ExamStorageRepository(),
        _engine = engine ?? ExamQuestionEngine(),
        _config = ExamDocumentConfig.blank(isArabic: initialArabic);

  final ExamStorageRepository _repo;
  final ExamQuestionEngine _engine;

  ExamDocumentConfig _config;
  GeneratedExamSnapshot? _snapshot;
  ExamExportMode _exportMode = ExamExportMode.examPlusAnswerKey;
  List<ExamDocumentConfig> _savedTemplates = const [];
  bool _isDirty = false;
  bool _loadingLibrary = false;

  ExamDocumentConfig get config => _config;
  GeneratedExamSnapshot? get snapshot => _snapshot;
  ExamExportMode get exportMode => _exportMode;
  List<ExamDocumentConfig> get savedTemplates => _savedTemplates;
  bool get isDirty => _isDirty;
  bool get loadingLibrary => _loadingLibrary;

  Future<void> loadSavedTemplates() async {
    _loadingLibrary = true;
    notifyListeners();
    _savedTemplates = await _repo.loadTemplates();
    _loadingLibrary = false;
    notifyListeners();
  }

  void startNewExam({
    ExamTemplatePreset? preset,
    bool isArabic = true,
  }) {
    _config = preset != null
        ? ExamDocumentConfig.fromTemplate(preset, isArabic: isArabic)
        : ExamDocumentConfig.blank(isArabic: isArabic);
    _snapshot = null;
    _exportMode = ExamExportMode.examPlusAnswerKey;
    _isDirty = true;
    notifyListeners();
  }

  Future<void> openSavedExam(ExamDocumentConfig saved) async {
    _config = saved;
    _snapshot = await _repo.loadSnapshot(saved.id);
    _exportMode = ExamExportMode.examPlusAnswerKey;
    _isDirty = false;
    notifyListeners();
  }

  Future<void> duplicateSavedExam(String id) async {
    await _repo.duplicateTemplate(id);
    await loadSavedTemplates();
  }

  Future<void> deleteSavedExam(String id) async {
    await _repo.deleteTemplate(id);
    await loadSavedTemplates();
  }

  Future<void> saveCurrentExam() async {
    final nowIso = DateTime.now().toIso8601String();
    final title = _config.metadata.title.trim();
    final updated = _config.copyWith(
      name: title.isNotEmpty ? title : _config.name,
      updatedAtIso: nowIso,
    );
    _config = updated;
    await _repo.saveTemplate(updated);
    if (_snapshot != null) {
      await _repo.saveSnapshot(_snapshot!);
    }
    _isDirty = false;
    await loadSavedTemplates();
  }

  Future<void> setCustomLogoBytes(Uint8List bytes) async {
    final path = await _repo.saveLogoFile(bytes, _config.id);
    updateMetadata(
      _config.metadata.copyWith(customLogoPath: path, useAppLogo: false),
    );
  }

  void _touch(ExamDocumentConfig next, {bool invalidateSnapshot = false}) {
    _config = next.copyWith(updatedAtIso: DateTime.now().toIso8601String());
    if (invalidateSnapshot) _snapshot = null;
    _isDirty = true;
    notifyListeners();
  }

  void updateMetadata(ExamMetadata meta) =>
      _touch(_config.copyWith(metadata: meta));

  void updateLayout(ExamLayoutConfig layout) =>
      _touch(_config.copyWith(layout: layout));

  void updateStyle(ExamStyleConfig style) =>
      _touch(_config.copyWith(style: style));

  void setExportMode(ExamExportMode mode) {
    _exportMode = mode;
    notifyListeners();
  }

  void applyTemplatePreset(ExamTemplatePreset preset, {bool isArabic = true}) {
    final t = ExamDocumentConfig.fromTemplate(preset, isArabic: isArabic);
    _touch(
      _config.copyWith(
        layout: t.layout,
        style: t.style,
      ),
    );
  }

  void setTargetTotalQuestions(int? target) {
    if (target == null) {
      _touch(_config.copyWith(clearTargetTotal: true));
    } else {
      _touch(_config.copyWith(targetTotalQuestions: target.clamp(1, 500)));
    }
  }

  void syncTargetToAllocated() {
    _touch(_config.copyWith(clearTargetTotal: true));
  }

  void distributeRemainingEvenly() {
    final target = _config.targetTotalQuestions;
    if (target == null || _config.sections.isEmpty) return;
    final rem = _config.remainingQuestions;
    if (rem == 0) return;

    final updated = _config.sections.toList();
    if (rem > 0) {
      for (var i = 0; i < rem; i++) {
        final idx = i % updated.length;
        updated[idx] = updated[idx].copyWith(
          questionCount: updated[idx].questionCount + 1,
        );
      }
    } else {
      var toRemove = -rem;
      var guard = 0;
      while (toRemove > 0 && guard < 1000) {
        guard++;
        final idx = guard % updated.length;
        if (updated[idx].questionCount > 1) {
          updated[idx] = updated[idx].copyWith(
            questionCount: updated[idx].questionCount - 1,
          );
          toRemove--;
        }
      }
    }
    _touch(_config.copyWith(sections: updated), invalidateSnapshot: true);
  }

  void addSection(ExamSectionConfig section) {
    _touch(
      _config.copyWith(sections: [..._config.sections, section]),
      invalidateSnapshot: true,
    );
  }

  void updateSection(ExamSectionConfig updated) {
    final list = _config.sections
        .map((s) => s.id == updated.id ? updated : s)
        .toList();
    _touch(_config.copyWith(sections: list), invalidateSnapshot: true);
  }

  void duplicateSection(String sectionId) {
    final idx = _config.sections.indexWhere((s) => s.id == sectionId);
    if (idx < 0) return;
    final orig = _config.sections[idx];
    final copy = orig.copyWith(
      id: 'sec_${DateTime.now().microsecondsSinceEpoch}',
      title: '${orig.title} (2)',
    );
    final list = _config.sections.toList()..insert(idx + 1, copy);
    _touch(_config.copyWith(sections: list), invalidateSnapshot: true);
  }

  void removeSection(String sectionId) {
    final list = _config.sections.where((s) => s.id != sectionId).toList();
    _touch(_config.copyWith(sections: list), invalidateSnapshot: true);
  }

  void reorderSections(int oldIndex, int newIndex, {bool adjustIndex = true}) {
    if (adjustIndex && newIndex > oldIndex) newIndex--;
    final list = _config.sections.toList();
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);

    // If snapshot exists, reorder snapshot sections in lockstep and renumber!
    GeneratedExamSnapshot? nextSnap;
    final curSnap = _snapshot;
    if (curSnap != null) {
      final map = {for (final s in curSnap.sectionSnapshots) s.sectionId: s};
      final reordered = <GeneratedExamSection>[];
      var g = 1;
      for (final sec in list) {
        final sSnap = map[sec.id];
        if (sSnap == null) continue;
        final renum = <ExamQuestion>[];
        for (var i = 0; i < sSnap.questions.length; i++) {
          renum.add(
            sSnap.questions[i].copyWith(globalNumber: g++, sectionNumber: i + 1),
          );
        }
        reordered.add(sSnap.copyWith(questions: renum));
      }
      nextSnap = curSnap.copyWith(sectionSnapshots: reordered);
    }

    _config = _config.copyWith(
      sections: list,
      updatedAtIso: DateTime.now().toIso8601String(),
    );
    if (nextSnap != null) _snapshot = nextSnap;
    _isDirty = true;
    notifyListeners();
  }

  /// Ensures a valid [GeneratedExamSnapshot] exists matching [_config].
  GeneratedExamSnapshot ensureSnapshotGenerated({
    bool forceRegenerate = false,
    int? seed,
  }) {
    final cur = _snapshot;
    if (!forceRegenerate &&
        cur != null &&
        ExamQuestionValidator.validateSnapshot(cur, _config) == null) {
      return cur;
    }
    final generated = _engine.generateExam(_config, seed: seed);
    _snapshot = generated;
    notifyListeners();
    return generated;
  }

  void reorderQuestionInSection(
    String sectionId,
    int oldIndex,
    int newIndex, {
    bool adjustIndex = true,
  }) {
    final snap = _snapshot;
    if (snap == null) return;
    if (adjustIndex && newIndex > oldIndex) newIndex--;

    final secIdx =
        snap.sectionSnapshots.indexWhere((s) => s.sectionId == sectionId);
    if (secIdx < 0) return;

    final sections = snap.sectionSnapshots.toList();
    final qs = sections[secIdx].questions.toList();
    final moved = qs.removeAt(oldIndex);
    qs.insert(newIndex, moved);
    sections[secIdx] = sections[secIdx].copyWith(questions: qs);

    _snapshot = _renumberSnapshot(snap.copyWith(sectionSnapshots: sections));
    _isDirty = true;
    notifyListeners();
  }

  void rerollQuestion(String sectionId, int questionIndex) {
    final snap = _snapshot;
    if (snap == null) return;
    final secCfg = _config.sections.where((s) => s.id == sectionId).firstOrNull;
    final secIdx =
        snap.sectionSnapshots.indexWhere((s) => s.sectionId == sectionId);
    if (secCfg == null || secIdx < 0) return;

    final oldList = snap.sectionSnapshots[secIdx].questions;
    if (questionIndex < 0 || questionIndex >= oldList.length) return;
    final oldQ = oldList[questionIndex];
    final avoid = oldList.map((q) => q.signature).toSet();

    final replacement = _engine.generateSingleQuestion(
      secCfg,
      globalNumber: oldQ.globalNumber,
      sectionNumber: oldQ.sectionNumber,
      avoidSignatures: avoid,
    );
    final newList = oldList.toList();
    newList[questionIndex] = replacement;
    final sections = snap.sectionSnapshots.toList();
    sections[secIdx] = sections[secIdx].copyWith(questions: newList);

    _snapshot = snap.copyWith(sectionSnapshots: sections);
    _isDirty = true;
    notifyListeners();
  }

  GeneratedExamSnapshot _renumberSnapshot(GeneratedExamSnapshot snap) {
    var g = 1;
    final nextSecs = <GeneratedExamSection>[];
    for (final s in snap.sectionSnapshots) {
      final renum = <ExamQuestion>[];
      for (var i = 0; i < s.questions.length; i++) {
        renum.add(
          s.questions[i].copyWith(globalNumber: g++, sectionNumber: i + 1),
        );
      }
      nextSecs.add(s.copyWith(questions: renum));
    }
    return snap.copyWith(sectionSnapshots: nextSecs);
  }

  /// Generates print-ready vector PDF bytes for the active snapshot & mode.
  Future<Uint8List> buildPdfBytes({
    required bool isArabic,
    ExamPdfLabels? labels,
  }) {
    final snap = ensureSnapshotGenerated();
    return ExamPdfBuilder.buildPdf(
      config: _config,
      snapshot: snap,
      exportMode: _exportMode,
      isArabic: isArabic,
      labels: labels,
    );
  }
}
