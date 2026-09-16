/// Thrown when a local storage read/write operation fails.
class StorageException implements Exception {
  const StorageException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() {
    if (cause == null) return 'StorageException: $message';
    return 'StorageException: $message (cause: $cause)';
  }
}
