// Ponto de entrada com configuração do Flutter Modular
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import 'controllers/connection_controller.dart';
import 'pages/connection_page.dart';
import 'services/websocket_service.dart';

void main() {
  runApp(ModularApp(module: AppModule(), child: const AppWidget()));
}

class AppWidget extends StatelessWidget {
  const AppWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'FlyTrack WebSocket',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      routerConfig: Modular.routerConfig,
    );
  }
}

class AppModule extends Module {
  @override
  void binds(i) {
    i.addSingleton<WebSocketService>(WebSocketService.new);
    i.addLazySingleton<ConnectionController>(ConnectionController.new);
  }

  @override
  void routes(r) {
    r.child('/', child: (_) => const ConnectionPage());
  }
}
