import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'data/repositories/registry_repository.dart';
import 'ui/core/routing/app_router.dart';
import 'ui/core/theme/civic_theme.dart';
import 'ui/core/theme/theme_controller.dart';
import 'ui/core/widgets/external_link_launcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = OfflineRegistryRepository();
  final bundle = await repository.load();
  runApp(CivicDeskApp(bundle: bundle));
}

/// Root Flutter 3.50 (`package:material_ui`) application for CivicDesk.
///
/// Consumes [CivicRegistryBundle] + [packages/civicdesk_core] offline with:
/// - WCAG 2.2 AA + AAA Light ("Courthouse Stone") and Dark ("Deep Marine") themes
/// - OS High Contrast Light & Dark overrides (Layer 1 Precedence)
/// - RAM-only [CivicThemeController] defaulting to OS `ThemeMode.system`
///   with opt-in offline NOAA `Solar Auto` sunrise/sunset switching.
class CivicDeskApp extends StatefulWidget {
  const CivicDeskApp({
    required this.bundle,
    this.themeController,
    this.launcher,
    this.asOfOverride,
    this.initialLocation = '/',
    super.key,
  });

  final CivicRegistryBundle bundle;
  final CivicThemeController? themeController;
  final CivicExternalLauncher? launcher;
  final String? asOfOverride;
  final String initialLocation;

  @override
  State<CivicDeskApp> createState() => _CivicDeskAppState();
}

class _CivicDeskAppState extends State<CivicDeskApp> {
  late final CivicThemeController _themeController;
  late final bool _ownsThemeController;
  late final CivicExternalLauncher _launcher;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _ownsThemeController = widget.themeController == null;
    _themeController = widget.themeController ?? CivicThemeController();
    _launcher = widget.launcher ?? CivicExternalLauncher();
    _router = buildCivicRouter(
      bundle: widget.bundle,
      themeController: _themeController,
      launcher: _launcher,
      asOfOverride: widget.asOfOverride,
      initialLocation: widget.initialLocation,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    if (_ownsThemeController) {
      _themeController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeController,
      builder: (context, _) {
        return MaterialApp.router(
          title: JurisdictionRegistry.steward.siteName,
          debugShowCheckedModeBanner: false,
          themeMode: _themeController.themeMode,
          theme: CivicTheme.light(),
          darkTheme: CivicTheme.dark(),
          highContrastTheme: CivicTheme.highContrastLight(),
          highContrastDarkTheme: CivicTheme.highContrastDark(),
          routerConfig: _router,
        );
      },
    );
  }
}
