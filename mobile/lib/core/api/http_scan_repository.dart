import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'models/scan_result.dart';
import 'scan_repository.dart';

/// Version réelle : appelle le serveur de la personne B.
class HttpScanRepository implements ScanRepository {
  final Dio _dio;

  HttpScanRepository({required String baseUrl, required Duration timeout})
      : _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            // Le serveur gratuit peut mettre plus de 50 s à se réveiller.
            connectTimeout: timeout,
            sendTimeout: timeout,
            receiveTimeout: timeout,
          ),
        );

  @override
  Future<ScanResult> createScan({
    required List<ScanPhoto> photos,
    void Function(double progress)? onProgress,
  }) async {
    // multipart/form-data : "images" (3 fichiers) + "angles" (3 textes), dans le même ordre.
    final form = FormData();
    for (final photo in photos) {
      form.files.add(MapEntry(
        'images',
        await MultipartFile.fromFile(
          photo.path,
          filename: '${photo.angle}.jpg',
          contentType: DioMediaType('image', 'jpeg'),
        ),
      ));
      form.fields.add(MapEntry('angles', photo.angle));
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/v1/scans',
        data: form,
        onSendProgress: (sent, total) {
          if (total > 0) onProgress?.call(sent / total);
        },
      );
      return ScanResult.fromJson(response.data!);
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  @override
  Future<bool> checkHealth() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/health');
      return response.data?['status'] == 'ok';
    } on DioException {
      return false;
    }
  }

  /// Code d'erreur envoyé par le serveur : {"error": {"code": ...}}
  /// (ou l'ancien format {"error": "code"} du faux serveur).
  String? _serverCode(Object? data) {
    if (data is Map) {
      final error = data['error'];
      if (error is String) return error;
      if (error is Map && error['code'] is String) {
        return error['code'] as String;
      }
    }
    return null;
  }

  /// Transforme une erreur réseau en message clair pour l'utilisateur.
  ApiException _toApiException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
            'timeout', 'Le serveur met trop de temps à répondre. Réessayez.');
      case DioExceptionType.connectionError:
        return const ApiException('no_connection',
            'Impossible de joindre le serveur. Vérifiez votre connexion.');
      default:
        break;
    }

    final status = e.response?.statusCode;
    final code = _serverCode(e.response?.data);

    if (code == 'no_face_detected') {
      return const ApiException('no_face_detected',
          "Aucun visage détecté. Placez votre visage dans l'ovale et réessayez.");
    }
    if (code == 'image_too_small') {
      return const ApiException('image_too_small',
          'Les photos sont trop petites. Rapprochez-vous un peu et réessayez.');
    }
    if (status == 413 || code == 'image_too_large') {
      return const ApiException(
          'image_too_large', 'Les photos sont trop lourdes. Réessayez.');
    }
    if (status == 415) {
      return const ApiException('unsupported_image',
          'Format de photo non pris en charge. Reprenez les photos et réessayez.');
    }
    if (status != null && status >= 500) {
      return const ApiException(
          'server_error', 'Erreur du serveur. Réessayez plus tard.');
    }
    if (status == 400 || status == 422) {
      return const ApiException('invalid_request',
          "Les photos n'ont pas pu être analysées. Reprenez-les et réessayez.");
    }
    return const ApiException('unknown', 'Une erreur est survenue. Réessayez.');
  }
}