import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'exam_models.dart';

/// File-backed local repository for saved exam blueprints, generated snapshots,
/// and custom academy/school logos so large libraries never bloat `SharedPreferences`.
class ExamStorageRepository {
  ExamStorageRepository({this.rootOverride});

  final Directory? rootOverride;

  Future<Directory> _baseDir() async {
    final base = rootOverride ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/exam_studio');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _templatesFile() async {
    final dir = await _baseDir();
    return File('${dir.path}/templates.json');
  }

  Future<Directory> _snapshotsDir() async {
    final dir = await _baseDir();
    final sub = Directory('${dir.path}/snapshots');
    if (!await sub.exists()) await sub.create(recursive: true);
    return sub;
  }

  Future<Directory> _logosDir() async {
    final dir = await _baseDir();
    final sub = Directory('${dir.path}/logos');
    if (!await sub.exists()) await sub.create(recursive: true);
    return sub;
  }

  Future<List<ExamDocumentConfig>> loadTemplates() async {
    try {
      final f = await _templatesFile();
      if (!await f.exists()) return const [];
      final raw = await f.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final list = decoded
          .whereType<Map<String, dynamic>>()
          .map(ExamDocumentConfig.fromJson)
          .toList();
      list.sort((a, b) => b.updatedAtIso.compareTo(a.updatedAtIso));
      return list;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeTemplates(List<ExamDocumentConfig> items) async {
    final f = await _templatesFile();
    await f.writeAsString(jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  Future<void> saveTemplate(ExamDocumentConfig config) async {
    final list = (await loadTemplates()).toList();
    final idx = list.indexWhere((e) => e.id == config.id);
    if (idx >= 0) {
      list[idx] = config;
    } else {
      list.insert(0, config);
    }
    await _writeTemplates(list);
  }

  Future<void> deleteTemplate(String id) async {
    final list = (await loadTemplates()).where((e) => e.id != id).toList();
    await _writeTemplates(list);
    final sDir = await _snapshotsDir();
    final sf = File('${sDir.path}/$id.json');
    if (await sf.exists()) {
      await sf.delete();
    }
  }

  Future<ExamDocumentConfig?> duplicateTemplate(String id) async {
    final list = await loadTemplates();
    final original = list.where((e) => e.id == id).firstOrNull;
    if (original == null) return null;
    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    final copy = original.copyWith(
      id: 'exam_copy_${now.microsecondsSinceEpoch}',
      name: '${original.name} (Copy)',
      createdAtIso: nowIso,
      updatedAtIso: nowIso,
    );
    await saveTemplate(copy);
    final origSnap = await loadSnapshot(id);
    if (origSnap != null) {
      await saveSnapshot(
        GeneratedExamSnapshot(
          configId: copy.id,
          seed: origSnap.seed,
          generatedAtIso: nowIso,
          sectionSnapshots: origSnap.sectionSnapshots,
        ),
      );
    }
    return copy;
  }

  Future<void> saveSnapshot(GeneratedExamSnapshot snapshot) async {
    final sDir = await _snapshotsDir();
    final f = File('${sDir.path}/${snapshot.configId}.json');
    await f.writeAsString(jsonEncode(snapshot.toJson()));
  }

  Future<GeneratedExamSnapshot?> loadSnapshot(String configId) async {
    try {
      final sDir = await _snapshotsDir();
      final f = File('${sDir.path}/$configId.json');
      if (!await f.exists()) return null;
      final decoded = jsonDecode(await f.readAsString());
      if (decoded is! Map<String, dynamic>) return null;
      return GeneratedExamSnapshot.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<String> saveLogoFile(Uint8List bytes, String examId) async {
    final lDir = await _logosDir();
    final f = File('${lDir.path}/logo_$examId.png');
    await f.writeAsBytes(bytes, flush: true);
    return f.path;
  }
}
