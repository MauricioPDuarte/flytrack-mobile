// Modelo de configuração e status da conexão
import 'package:flutter/material.dart';

enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  error,
}

class ConnectionConfig {
  final String host;
  final int port;
  final String id;
  final bool useSecure; // ws vs wss
  final int timeoutMs;
  final bool autoReconnect;

  const ConnectionConfig({
    required this.host,
    required this.port,
    required this.id,
    this.useSecure = false,
    this.timeoutMs = 10000,
    this.autoReconnect = true,
  });

  Uri toUri() => Uri(
        scheme: useSecure ? 'wss' : 'ws',
        host: host,
        port: port,
        pathSegments: [id],
      );
}

extension ConnectionStatusUi on ConnectionStatus {
  Color get color => switch (this) {
        ConnectionStatus.disconnected => Colors.grey,
        ConnectionStatus.connecting => Colors.orange,
        ConnectionStatus.connected => Colors.green,
        ConnectionStatus.error => Colors.red,
      };

  String get label => switch (this) {
        ConnectionStatus.disconnected => 'Desconectado',
        ConnectionStatus.connecting => 'Conectando…',
        ConnectionStatus.connected => 'Conectado',
        ConnectionStatus.error => 'Erro',
      };
}
