import 'dart:js_interop';

@JS('starkApiBaseUrl')
external JSString? get _starkApiBaseUrl;

String? get runtimeApiUrl => _starkApiBaseUrl?.toDart;
