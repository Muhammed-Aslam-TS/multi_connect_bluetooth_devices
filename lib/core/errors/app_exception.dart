/// Structured application error representation for Bluetooth, audio, and storage.
class AppException implements Exception {
  const AppException({
    required this.code,
    required this.message,
    this.details,
  });

  final String code;
  final String message;
  final String? details;

  @override
  String toString() => 'AppException($code): $message';
}
