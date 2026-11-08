/// Erreur de l'API avec un code stable et un message en français.
class ApiException implements Exception {
  /// Codes : no_face_detected, image_too_large, timeout,
  /// no_connection, server_error, unknown
  final String code;
  final String message;

  const ApiException(this.code, this.message);

  @override
  String toString() => 'ApiException($code): $message';
}