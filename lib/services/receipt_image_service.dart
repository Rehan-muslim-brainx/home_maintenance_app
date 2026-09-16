import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../storage/storage_exception.dart';

/// Copies picked receipt images into the app documents folder for durable paths.
class ReceiptImageService {
  ReceiptImageService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  /// Persists [sourcePath] under `receipts/` and returns the new absolute path.
  Future<String> persistReceipt(String sourcePath) async {
    try {
      final source = File(sourcePath);
      if (!await source.exists()) {
        throw const StorageException('Selected receipt image was not found.');
      }

      final docs = await getApplicationDocumentsDirectory();
      if (p.isWithin(docs.path, sourcePath)) {
        return sourcePath;
      }

      final receiptsDir = Directory(p.join(docs.path, 'receipts'));
      if (!await receiptsDir.exists()) {
        await receiptsDir.create(recursive: true);
      }

      final extension = p.extension(sourcePath).isEmpty
          ? '.jpg'
          : p.extension(sourcePath);
      final destPath = p.join(receiptsDir.path, '${_uuid.v4()}$extension');
      final saved = await source.copy(destPath);
      return saved.path;
    } on StorageException {
      rethrow;
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        StorageException('Failed to save receipt image.', cause: error),
        stackTrace,
      );
    }
  }
}
