import 'dart:convert';
import 'dart:typed_data';

import 'package:annex/data/remote/api_client.dart';
import 'package:annex/data/remote/api_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

// fake network adapter
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.reply);

  final Future<ResponseBody> Function(RequestOptions options) reply;
  RequestOptions? lastRequest;

  // return the canned reply
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastRequest = options;
    return reply(options);
  }

  @override
  void close({bool force = false}) {}
}

// build a json response
ResponseBody _json(int status, Object body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  late ApiClient client;
  late _FakeAdapter adapter;

  // client with fake adapter
  ApiClient clientWith(Future<ResponseBody> Function(RequestOptions options) reply) {
    adapter = _FakeAdapter(reply);
    final Dio dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'))
      ..httpClientAdapter = adapter;
    return ApiClient.withDio(dio)..useToken(() => 'test-token');
  }

  // token header test
  test('sends the stored token and returns the decoded object', () async {
    client = clientWith((_) async => _json(200, <String, dynamic>{'id': 'h1'}));

    final Map<String, dynamic> result = await client.getObject('/houses/mine');

    expect(result['id'], 'h1');
    expect(adapter.lastRequest?.headers['Authorization'], 'Bearer test-token');
  });

  // version conflict test
  test('a 409 keeps the server copy in the exception', () async {
    client = clientWith(
      (_) async => _json(409, <String, dynamic>{
        'error': 'version_conflict',
        'message': 'Someone changed this first',
        'server': <String, dynamic>{'id': 'i1', 'version': 4, 'name': 'Rice 5kg'},
      }),
    );

    final ApiException problem = await _failure(client.put('/shopping-items/i1', body: <String, dynamic>{}));

    expect(problem.isConflict, isTrue);
    expect(problem.statusCode, 409);
    expect(problem.server?['version'], 4);
    expect(problem.server?['name'], 'Rice 5kg');
  });

  // validation error test
  test('a 400 exposes field messages', () async {
    client = clientWith(
      (_) async => _json(400, <String, dynamic>{
        'error': 'validation_failed',
        'message': 'Check the form',
        'fields': <String, String>{'name': 'Name is required'},
      }),
    );

    final ApiException problem = await _failure(
      client.post('/shopping-items', body: <String, dynamic>{}),
    );

    expect(problem.isValidationProblem, isTrue);
    expect(problem.fields['name'], 'Name is required');
  });

  // server error test
  test('a 500 is reported as a server problem', () async {
    client = clientWith((_) async => _json(500, <String, dynamic>{'error': 'server_error'}));

    final ApiException problem = await _failure(client.getObject('/houses/mine'));

    expect(problem.isServerProblem, isTrue);
  });

  // network error test
  test('no answer at all is a network problem, not a crash', () async {
    client = clientWith(
      (RequestOptions options) async => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'no route to host',
      ),
    );

    final ApiException problem = await _failure(client.getList('/houses/mine'));

    expect(problem.isNetworkProblem, isTrue);
    expect(problem.code, 'network_error');
  });
}

// catch the expected exception
Future<ApiException> _failure(Future<Object?> call) async {
  try {
    await call;
  } on ApiException catch (problem) {
    return problem;
  }
  fail('expected an ApiException');
}
