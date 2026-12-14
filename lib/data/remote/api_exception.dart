import 'package:dio/dio.dart';

// single api error type
class ApiException implements Exception {
  // constructor with error details
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.fields = const <String, String>{},
    this.server,
  });

  // http status or zero
  final int statusCode;

  // machine error code
  final String code;

  // server message for snackbar
  final String message;

  // field errors from server
  final Map<String, String> fields;

  // server copy of record
  final Map<String, dynamic>? server;

  // quick error type checks
  bool get isNetworkProblem => statusCode == 0;
  bool get isUnauthorized => statusCode == 401;
  bool get isConflict => code == 'version_conflict';
  bool get isValidationProblem => statusCode == 400;
  bool get isServerProblem => statusCode >= 500;

  // build from error body
  factory ApiException.fromBody(int statusCode, Object? body) {
    // read json body safely
    final Map<String, dynamic> json = body is Map ? Map<String, dynamic>.from(body) : <String, dynamic>{};
    final Map<String, String> fields = <String, String>{};
    final Object? rawFields = json['fields'];
    // copy field messages
    if (rawFields is Map) {
      rawFields.forEach((Object? key, Object? value) {
        fields['$key'] = '$value';
      });
    }
    final Object? server = json['server'];
    // build exception from body
    return ApiException(
      statusCode: statusCode,
      code: json['error'] as String? ?? _codeForStatus(statusCode),
      message: json['message'] as String? ?? _messageForStatus(statusCode),
      fields: fields,
      server: server is Map ? Map<String, dynamic>.from(server) : null,
    );
  }

  // convert dio error
  factory ApiException.fromDio(DioException error) {
    final Response<dynamic>? response = error.response;
    // no response means network error
    if (response == null) {
      return ApiException(
        statusCode: 0,
        code: 'network_error',
        message: error.type == DioExceptionType.connectionTimeout ||
                error.type == DioExceptionType.receiveTimeout
            ? 'The server is taking too long. We will try again later.'
            : 'No connection. Your changes are safe on this phone.',
      );
    }
    // use server error body
    return ApiException.fromBody(response.statusCode ?? 0, response.data);
  }

  // default code per status
  static String _codeForStatus(int status) {
    switch (status) {
      case 400:
        return 'validation_failed';
      case 401:
        return 'unauthorized';
      case 403:
        return 'forbidden';
      case 404:
        return 'not_found';
      case 409:
        return 'version_conflict';
      default:
        return 'server_error';
    }
  }

  // default message per status
  static String _messageForStatus(int status) {
    switch (status) {
      case 400:
        return 'Some details were not accepted. Please check the form.';
      case 401:
        return 'Your session expired. Please sign in again.';
      case 403:
        return 'You are not a member of this house.';
      case 404:
        return 'That record no longer exists on the server.';
      case 409:
        return 'Someone else changed this record first.';
      default:
        return 'The server had a problem. We will try again later.';
    }
  }

  // readable error text
  @override
  String toString() => 'ApiException($statusCode $code): $message';
}
