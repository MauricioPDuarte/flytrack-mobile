// Página principal: UI de conexão com WebSocket
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../controllers/connection_controller.dart';
import '../models/connection_model.dart';

class ConnectionPage extends StatefulWidget {
  const ConnectionPage({super.key});

  @override
  State<ConnectionPage> createState() => _ConnectionPageState();
}

class _ConnectionPageState extends State<ConnectionPage> {
  late final ConnectionController controller;
  final TextEditingController _messageCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller = Modular.get<ConnectionController>();
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('WebSocket - Conexão')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StatusBadge(controller: controller),
            const SizedBox(height: 16),

            // Host
            TextField(
              controller: controller.hostController,
              decoration: const InputDecoration(
                labelText: 'Host',
                hintText: 'ex: 192.168.1.100',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Porta
            TextField(
              controller: controller.portController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Porta',
                hintText: 'ex: 8787',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // ID
            TextField(
              controller: controller.idController,
              decoration: const InputDecoration(
                labelText: 'ID',
                hintText: 'Identificador único',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Opções
            Row(
              children: [
                Expanded(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: controller.useSecure,
                    builder: (_, secure, __) => SwitchListTile(
                      title: const Text('Usar WSS (seguro)'),
                      value: secure,
                      onChanged: (v) => controller.useSecure.value = v,
                    ),
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: controller.autoReconnect,
                    builder: (_, auto, __) => SwitchListTile(
                      title: const Text('Auto-reconectar'),
                      value: auto,
                      onChanged: (v) => controller.autoReconnect.value = v,
                    ),
                  ),
                ),
              ],
            ),

            // Timeout
            ValueListenableBuilder<int>(
              valueListenable: controller.timeoutMs,
              builder: (_, timeout, __) => Row(
                children: [
                  Expanded(
                    child: Slider(
                      label: '$timeout ms',
                      min: 1000,
                      max: 30000,
                      divisions: 29,
                      value: timeout.toDouble(),
                      onChanged: (v) => controller.timeoutMs.value = v.round(),
                    ),
                  ),
                  SizedBox(
                    width: 100,
                    child: Text('$timeout ms'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Botões
            ValueListenableBuilder<ConnectionStatus>(
              valueListenable: controller.status,
              builder: (_, st, __) => Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: Icon(
                        st == ConnectionStatus.connected
                            ? Icons.link_off
                            : Icons.link,
                      ),
                      label: Text(st == ConnectionStatus.connected
                          ? 'Desconectar'
                          : 'Conectar'),
                      onPressed: st == ConnectionStatus.connecting
                          ? null
                          : () => controller.toggleConnection(),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Envio de mensagem de teste (opcional)
            ValueListenableBuilder<ConnectionStatus>(
              valueListenable: controller.status,
              builder: (_, st, __) => Opacity(
                opacity: st == ConnectionStatus.connected ? 1 : 0.4,
                child: IgnorePointer(
                  ignoring: st != ConnectionStatus.connected,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Mensagem de teste',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => controller.sendTestMessage(_messageCtrl.text),
                        child: const Text('Enviar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Mensagem de erro amigável
            ValueListenableBuilder<String?>(
              valueListenable: controller.error,
              builder: (_, err, __) => AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: err == null ? 0 : 1,
                child: err == null
                    ? const SizedBox.shrink()
                    : Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          border: Border.all(color: Colors.red.shade200),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error, color: Colors.red),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Erro: $err',
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final ConnectionController controller;

  const _StatusBadge({required this.controller});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ConnectionStatus>(
      valueListenable: controller.status,
      builder: (_, st, __) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: st.color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: st.color),
        ),
        child: Row(
          children: [
            Icon(
              switch (st) {
                ConnectionStatus.disconnected => Icons.radio_button_unchecked,
                ConnectionStatus.connecting => Icons.timelapse,
                ConnectionStatus.connected => Icons.check_circle,
                ConnectionStatus.error => Icons.error,
              },
              color: st.color,
            ),
            const SizedBox(width: 8),
            Text(
              st.label,
              style: TextStyle(
                color: st.color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
