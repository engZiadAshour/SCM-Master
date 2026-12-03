import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';
import '../storage/session_storage.dart';
import '../../features/inspection/data/inspection_model.dart';

abstract interface class LiveFeedService {
  Stream<InspectionModel> get inspections;
  Future<void> connect({required String facilityId});
  Future<void> disconnect();
}

class WebSocketLiveFeedService implements LiveFeedService {
  WebSocketLiveFeedService(this._sessionStorage);

  final SessionStorage _sessionStorage;
  final _controller = StreamController<InspectionModel>.broadcast();
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  bool _disposed = false;
  int _attempt = 0;

  @override
  Stream<InspectionModel> get inspections => _controller.stream;

  @override
  Future<void> connect({required String facilityId}) async {
    await _subscription?.cancel();
    _reconnectTimer?.cancel();

    final token = await _sessionStorage.readToken();
    final base = Uri.parse(AppConfig.apiBaseUrl);
    final scheme = base.scheme == 'https' ? 'wss' : 'ws';
    final path =
        '${base.path.replaceFirst(RegExp(r'/$'), '')}/live/inspections';

    // Build the URI; pass the auth token as a query parameter because the
    // web_socket_channel 3.x public API no longer exposes a `headers` argument.
    final uri = Uri(
      scheme: scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: path,
      queryParameters: {
        'facility_id': facilityId,
        if (token != null && token.isNotEmpty) 'token': token,
      },
    );

    try {
      _channel = WebSocketChannel.connect(
        uri,
        protocols: const ['freshguard.v1'],
      );
      await _channel!.ready;
      _attempt = 0;

      _subscription = _channel!.stream.listen(
        (event) {
          try {
            final decoded = jsonDecode(event as String) as Map;
            final envelope = Map<String, dynamic>.from(decoded);
            final payload = Map<String, dynamic>.from(
              envelope['data'] as Map? ?? envelope,
            );
            _controller.add(InspectionModel.fromApi(payload));
          } catch (error) {
            debugPrint('FreshGuard live event ignored: $error');
          }
        },
        onError: (Object error, StackTrace stack) {
          debugPrint('FreshGuard live feed error: $error');
          _scheduleReconnect(facilityId);
        },
        onDone: () => _scheduleReconnect(facilityId),
      );
    } catch (error) {
      debugPrint('FreshGuard live feed unavailable: $error');
      _scheduleReconnect(facilityId);
    }
  }

  void _scheduleReconnect(String facilityId) {
    if (_disposed || _reconnectTimer?.isActive == true) return;
    _attempt++;
    final exponent = _attempt.clamp(0, 5);
    final seconds = (1 << exponent).clamp(2, 30);
    _reconnectTimer = Timer(Duration(seconds: seconds), () {
      if (!_disposed) connect(facilityId: facilityId);
    });
  }

  @override
  Future<void> disconnect() async {
    _reconnectTimer?.cancel();
    await _subscription?.cancel();
    await _channel?.sink.close();
    _channel = null;
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
    await _controller.close();
  }
}
