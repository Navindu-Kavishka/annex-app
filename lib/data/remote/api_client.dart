import 'package:dio/dio.dart';

import '../../core/constants.dart';
import '../remote/api_exception.dart';

// wrap dio api calls
class ApiClient {
  // constructor with given dio
  ApiClient.withDio(this._dio);

  // build dio with interceptor
  factory ApiClient({String baseUrl = ApiConfig.baseUrl}) {
    // dio with base options
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        responseType: ResponseType.json,
        headers: <String, dynamic>{'Content-Type': 'application/json'},
        // accept 4xx responses
        validateStatus: (int? status) => status != null && status < 500,
      ),
    );
    return ApiClient.withDio(dio);
  }

  // dio instance
  final Dio _dio;

  Dio get dio => _dio;

  // add bearer token header
  void useToken(String? Function() tokenProvider) {
    // auth header interceptor
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) {
          final String? token = tokenProvider();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  // get single object
  Future<Map<String, dynamic>> getObject(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final Response<dynamic> response = await _send(
      () => _dio.get<dynamic>(path, queryParameters: query),
    );
    return _asObject(response);
  }

  // get list of objects
  Future<List<Map<String, dynamic>>> getList(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final Response<dynamic> response = await _send(
      () => _dio.get<dynamic>(path, queryParameters: query),
    );
    // check response is list
    final Object? data = response.data;
    if (data is List) {
      return data.whereType<Map>().map(Map<String, dynamic>.from).toList();
    }
    throw ApiException.fromBody(response.statusCode ?? 0, data);
  }

  // post request
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final Response<dynamic> response = await _send(
      () => _dio.post<dynamic>(path, data: body),
    );
    return _asObject(response);
  }

  // put request
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final Response<dynamic> response = await _send(
      () => _dio.put<dynamic>(path, data: body),
    );
    return _asObject(response);
  }

  // delete request
  Future<void> delete(String path) async {
    await _send(() => _dio.delete<dynamic>(path));
  }

  // run request and map errors
  Future<Response<dynamic>> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final Response<dynamic> response = await call();
      final int status = response.statusCode ?? 0;
      // error status check
      if (status >= 400) {
        throw ApiException.fromBody(status, response.data);
      }
      return response;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  // response body as map
  Map<String, dynamic> _asObject(Response<dynamic> response) {
    final Object? data = response.data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data == null) return <String, dynamic>{};
    // unknown response error
    throw const ApiException(
      statusCode: 0,
      code: 'bad_response',
      message: 'The server sent something we did not understand.',
    );
  }
}
