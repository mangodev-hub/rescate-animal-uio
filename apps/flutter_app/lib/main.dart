import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/di/injection_container.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // URLs limpias en web: /seguimiento/ABC123 (enlace directo de WhatsApp, RF07).
  usePathUrlStrategy();
  await initializeDateFormatting('es');
  await initDependencies();
  runApp(const HuellasApp());
}
