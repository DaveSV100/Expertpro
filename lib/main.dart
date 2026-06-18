import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/supabase_config.dart';
import 'core/theme.dart';
import 'router/app_router.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
  }

  final appState = AppState.create();
  // Restore a persisted login (no-op in mock mode / when not signed in).
  await appState.auth.restoreSession();

  runApp(ExpertProApp(appState: appState));
}

class ExpertProApp extends StatefulWidget {
  const ExpertProApp({super.key, required this.appState});

  final AppState appState;

  @override
  State<ExpertProApp> createState() => _ExpertProAppState();
}

class _ExpertProAppState extends State<ExpertProApp> {
  late final router = buildRouter(widget.appState);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: widget.appState,
      child: MaterialApp.router(
        title: 'ExpertPro — Hire trusted pros',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    );
  }
}
