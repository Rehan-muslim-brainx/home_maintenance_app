import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../storage/storage_exception.dart';

/// Copies picked asset photos into the app documents folder for durable paths.
class AssetPhotoService {
  AssetPhotoService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  /// Persists [sourcePath] under `asset_photos/` and returns the new path.
  ///
  /// If [sourcePath] is already inside the app documents folder, returns it
  /// unchanged (avoids re-copying on edit when the photo was not changed).
  Future<String> persistPhoto(String sourcePath) async {
    try {
      final source = File(sourcePath);
      if (!await source.exists()) {
        throw const StorageException('Selected asset photo was not found.');
      }

      final docs = await getApplicationDocumentsDirectory();
      if (p.isWithin(docs.path, sourcePath)) {
        return sourcePath;
      }

      final photosDir = Directory(p.join(docs.path, 'asset_photos'));
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }

      final extension = p.extension(sourcePath).isEmpty
          ? '.jpg'
          : p.extension(sourcePath);
      final destPath = p.join(photosDir.path, '${_uuid.v4()}$extension');
      final saved = await source.copy(destPath);
      return saved.path;
    } on StorageException {
      rethrow;
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        StorageException('Failed to save asset photo.', cause: error),
        stackTrace,
      );
    }
  }
}
