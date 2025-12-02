// Service responsável por gerenciar a conexão WebSocket
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/io.dart';

import '../models/connection_model.dart';

typedef OnMessage = void Function(dynamic message);

class WebSocketService {
  final ValueNotifier<ConnectionStatus> status =
      ValueNotifier(ConnectionStatus.disconnected);
  final ValueNotifier<String?> errorMessage = ValueNotifier<String?>(null);

  IOWebSocketChannel? _channel;
  WebSocket? _socket;
  StreamSubscription? _subscription;
  Timer? _retryTimer;

  int _retryCount = 0;
  ConnectionConfig? _lastConfig;

  OnMessage? onMessage;

  /// Conecta ao servidor com timeout e (opcional) auto-reconexão.
  Future<void> connect(ConnectionConfig config) async {
    // Cancelar qualquer retry pendente para evitar concorrência com tentativa manual
    _retryTimer?.cancel();
    _retryTimer = null;

    if (status.value == ConnectionStatus.connected ||
        status.value == ConnectionStatus.connecting) {
      return;
    }

    _lastConfig = config;
    errorMessage.value = null;
    status.value = ConnectionStatus.connecting;

    final uri = config.toUri();

    try {
      final ws = await WebSocket.connect(uri.toString()).timeout(
        Duration(milliseconds: config.timeoutMs),
      );

      // Keep-alive para manter a conexão ativa
      ws.pingInterval = const Duration(seconds: 15);

      _socket = ws;
      _channel = IOWebSocketChannel(ws);

      _subscription = _channel!.stream.listen(
        (message) {
          print(message);
          onMessage?.call(message);
        },
        onError: (e, st) {
          errorMessage.value = e.toString();
          status.value = ConnectionStatus.error;
          _teardown();
          _handleDisconnectForRetry();
        },
        onDone: () {
          // Código 1000 indica fechamento limpo
          if (_socket?.closeCode == 1000) {
            status.value = ConnectionStatus.disconnected;
          } else {
            status.value = ConnectionStatus.error;
            errorMessage.value = 'Conexão encerrada inesperadamente';
          }
          _teardown();
          _handleDisconnectForRetry();
        },
      );

      status.value = ConnectionStatus.connected;
      _retryCount = 0; // reset ao conectar
    } on TimeoutException catch (e) {
      errorMessage.value = 'Timeout de conexão: ${e.message ?? ''}'.trim();
      status.value = ConnectionStatus.error;
      _teardown();
      _handleDisconnectForRetry();
    } on HandshakeException catch (e) {
      final msg = e.message;
      errorMessage.value =
          'Falha no handshake TLS: verifique uso de WSS e porta. Detalhes: $msg';
      status.value = ConnectionStatus.error;
      _teardown();
      _handleDisconnectForRetry();
    } on SocketException catch (e) {
      errorMessage.value = 'Falha de socket: ${e.message}';
      status.value = ConnectionStatus.error;
      _teardown();
      _handleDisconnectForRetry();
    } catch (e) {
      errorMessage.value = 'Erro: $e';
      status.value = ConnectionStatus.error;
      _teardown();
      _handleDisconnectForRetry();
    }
  }

  /// Envia mensagem quando conectado
  void send(dynamic data) {
    if (_socket == null || status.value != ConnectionStatus.connected) {
      throw StateError('Não conectado');
    }
    _socket!.add(data);
  }

  /// Desconecta manualmente e cancela qualquer tentativa de retry
  Future<void> disconnect({int code = 1000, String reason = 'bye'}) async {
    _retryTimer?.cancel();
    _retryTimer = null;

    await _teardown(closeCode: code, reason: reason);
    status.value = ConnectionStatus.disconnected;
  }

  void _handleDisconnectForRetry() {
    final cfg = _lastConfig;
    if (cfg == null || !cfg.autoReconnect) {
      return;
    }

    // Backoff exponencial simples: 1s, 2s, 4s, máx 16s
    final delaySeconds = (1 << _retryCount).clamp(1, 16);
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: delaySeconds), () {
      _retryCount = (_retryCount + 1).clamp(0, 10);
      // Não alterar status aqui; o método connect() vai gerenciar o estado
      unawaited(connect(cfg));
    });
  }

  Future<void> _teardown({int? closeCode, String? reason}) async {
    try {
      await _subscription?.cancel();
    } catch (_) {}
    _subscription = null;

    try {
      if (_socket != null) {
        await _socket!.close(closeCode ?? 1000, reason ?? 'bye');
      }
    } catch (_) {}
    _socket = null;
    _channel = null;
  }

  /// Liberar recursos ao sair
  Future<void> dispose() async {
    await disconnect();
    errorMessage.dispose();
    status.dispose();
  }
}
