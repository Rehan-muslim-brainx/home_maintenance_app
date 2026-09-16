import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../storage/storage_exception.dart';

/// Copies picked documents into the app documents folder for durable paths.
class AssetDocumentFileService {
  AssetDocumentFileService({
    Uuid? uuid,
    this._documentsRoot,
  }) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;
  final Directory? _documentsRoot;

  Future<Directory> _resolveDocumentsRoot() async {
    return _documentsRoot ?? await getApplicationDocumentsDirectory();
  }

  /// Persists [sourcePath] under `asset_documents/` and returns the new path.
  Future<String> persistDocument(String sourcePath, {String? preferredName}) async {
    try {
      final source = File(sourcePath);
      if (!await source.exists()) {
        throw const StorageException('Selected file was not found.');
      }

      final docs = await _resolveDocumentsRoot();
      if (p.isWithin(docs.path, sourcePath)) {
        return sourcePath;
      }

      final targetDir = Directory(p.join(docs.path, 'asset_documents'));
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      final originalName = preferredName ?? p.basename(sourcePath);
      final extension = p.extension(originalName).isEmpty
          ? (p.extension(sourcePath).isEmpty ? '' : p.extension(sourcePath))
          : p.extension(originalName);
      final safeBase = p.basenameWithoutExtension(originalName)
          .replaceAll(RegExp(r'[^\w\-. ]'), '_')
          .trim();
      final destName =
          '${_uuid.v4()}_${safeBase.isEmpty ? 'document' : safeBase}$extension';
      final destPath = p.join(targetDir.path, destName);
      final saved = await source.copy(destPath);
      return saved.path;
    } on StorageException {
      rethrow;
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        StorageException('Failed to save document.', cause: error),
        stackTrace,
      );
    }
  }

  /// Best-effort delete of a stored document file.
  Future<void> deleteDocumentFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Missing / locked files should not block Hive deletion.
    }
  }
}
