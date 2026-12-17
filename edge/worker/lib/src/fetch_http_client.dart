import 'dart:convert';
import 'dart:js_interop';

import 'package:http/http.dart' as http;

@JS('__civicdeskPostJson')
external JSPromise<JSString> _hostPostJson(
  JSString url,
  JSString headersJson,
  JSString body,
);

/// Bridges `package:http` requests inside `dart compile js` to the Worker's
/// native `fetch()` API without touching `XMLHttpRequest`.
final class WorkerFetchHttpClient extends http.BaseClient {
  WorkerFetchHttpClient();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final bytes = await request.finalize().toBytes();
    final bodyText = utf8.decode(bytes);
    final rawResult = await _hostPostJson(
      request.url.toString().toJS,
      jsonEncode(request.headers).toJS,
      bodyText.toJS,
    ).toDart;
    final parsed = jsonDecode(rawResult.toDart) as Map<String, Object?>;
    final status = (parsed['status'] as num?)?.toInt() ?? 500;
    final body = (parsed['body'] as String?) ?? '';
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(body)),
      status,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }
}
