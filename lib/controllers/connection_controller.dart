// Controller da página de conexão: gerencia inputs e estado reativo
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../models/connection_model.dart';
import '../services/websocket_service.dart';

class ConnectionController {
  final WebSocketService _service = Modular.get<WebSocketService>();

  // Inputs
  final TextEditingController hostController = TextEditingController();
  final TextEditingController portController = TextEditingController(text: '8787');
  final TextEditingController idController = TextEditingController();
  final ValueNotifier<bool> useSecure = ValueNotifier<bool>(false);
  final ValueNotifier<bool> autoReconnect = ValueNotifier<bool>(true);
  final ValueNotifier<int> timeoutMs = ValueNotifier<int>(10000);

  // Estado de UI
  final ValueNotifier<ConnectionStatus> status =
      ValueNotifier(ConnectionStatus.disconnected);
  final ValueNotifier<String?> error = ValueNotifier<String?>(null);

  ConnectionController() {
    // Propagar estados do service para a UI
    _service.status.addListener(() => status.value = _service.status.value);
    _service.errorMessage.addListener(() => error.value = _service.errorMessage.value);
  }

  String? validate() {
    final host = hostController.text.trim();
    final portStr = portController.text.trim();
    final id = idController.text.trim();

    if (host.isEmpty) return 'Host é obrigatório';
    final port = int.tryParse(portStr);
    if (port == null || port <= 0 || port > 65535) return 'Porta inválida';
    if (id.isEmpty) return 'ID é obrigatório';
    return null;
  }

  Future<void> connect() async {
    final validation = validate();
    if (validation != null) {
      error.value = validation;
      status.value = ConnectionStatus.error;
      return;
    }

    final config = ConnectionConfig(
      host: hostController.text.trim(),
      port: int.parse(portController.text.trim()),
      id: idController.text.trim(),
      useSecure: useSecure.value,
      timeoutMs: timeoutMs.value,
      autoReconnect: autoReconnect.value,
    );

    await _service.connect(config);
  }

  Future<void> disconnect() async => _service.disconnect();

  Future<void> toggleConnection() async {
    if (status.value == ConnectionStatus.connected) {
      await disconnect();
    } else {
      await connect();
    }
  }

  void sendTestMessage(String text) {
    if (text.isEmpty) return;
    try {
      _service.send(text);
    } catch (e) {
      error.value = e.toString();
      status.value = ConnectionStatus.error;
    }
  }

  Future<void> dispose() async {
    await _service.dispose();
    hostController.dispose();
    portController.dispose();
    idController.dispose();
    useSecure.dispose();
    autoReconnect.dispose();
    timeoutMs.dispose();
    status.dispose();
    error.dispose();
  }
}
