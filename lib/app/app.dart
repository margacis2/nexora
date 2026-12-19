import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/core_providers.dart';
import '../core/miniapp_runtime/miniapp_session_manager.dart';
import 'router/app_router.dart';
import 'theme/nexora_theme.dart';

/// Root Material 3 widget configuring bootstrap initialization, theme modes,
/// reduced-motion page transitions, GoRouter navigation, and memory-pressure hooks.
class NexoraApp extends ConsumerStatefulWidget {
  const NexoraApp({super.key});

  @override
  ConsumerState<NexoraApp> createState() => _NexoraAppState();
}

class _NexoraAppState extends ConsumerState<NexoraApp>
    with WidgetsBindingObserver {
  late final MiniAppSessionManager _sessionManager;
  bool _intentHandled = false;

  @override
  void initState() {
    super.initState();
    _sessionManager = ref.read(miniAppSessionManagerProvider);
    WidgetsBinding.instance.addObserver(this);
    final bridge = ref.read(androidPlatformBridgeProvider);
    bridge.setPlatformEventListeners(
      onTrimMemory: _sessionManager.handleTrimMemory,
      onOpenPdfUri: _openIncomingPdfUri,
    );
  }

  void _openIncomingPdfUri(String uri) {
    if (!mounted) return;
    final router = ref.read(appRouterProvider);
    router.push('/tools/pdf?path=${Uri.encodeComponent(uri)}');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_intentHandled) return;
    _intentHandled = true;
    final bridge = ref.read(androidPlatformBridgeProvider);
    bridge.consumePendingPdfIntent().then((uri) {
      if (uri != null && uri.isNotEmpty && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _openIncomingPdfUri(uri);
        });
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didHaveMemoryPressure() {
    _sessionManager.handleTrimMemory(60);
  }

  @override
  Widget build(BuildContext context) {
    final bootstrap = ref.watch(appBootstrapProvider);
    final themeMode = ref.watch(themeModeProvider);
    final flags = ref.watch(featureFlagsProvider);
    final auroraTokens = ref.watch(auroraThemeProvider);
    final router = ref.watch(appRouterProvider);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final lightTheme = flags.auroraThemes
        ? auroraTokens.toThemeData()
        : NexoraTheme.light(reduceMotion: reduceMotion);
    final darkTheme = flags.auroraThemes
        ? auroraTokens.toThemeData()
        : NexoraTheme.dark(reduceMotion: reduceMotion);

    return MaterialApp.router(
      title: 'NEXORA',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: flags.auroraThemes
          ? (auroraTokens.brightness == Brightness.light
              ? ThemeMode.light
              : ThemeMode.dark)
          : themeMode,
      routerConfig: router,
      builder: (context, child) {
        return bootstrap.when(
          data: (_) => child ?? const SizedBox.shrink(),
          loading: () => const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          ),
          error: (err, _) => Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 42),
                    const SizedBox(height: 12),
                    const Text(
                      'NEXORA startup error',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(err.toString(), textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
