import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../data/vault_memory_store.dart';
import '../../features/bridges/bridges_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/info/about_screen.dart';
import '../../features/info/helpers_screen.dart';
import '../../features/open_rules/open_rules_screen.dart';
import '../../features/triage/safety_workflow_screen.dart';
import '../../features/triage/triage_screen.dart';
import '../theme/theme_controller.dart';
import '../widgets/civic_shell.dart';
import '../widgets/external_link_launcher.dart';
import '../widgets/quick_exit_bar.dart';

/// Creates CivicDesk's declarative [GoRouter] using [ShellRoute] for persistent
/// adaptive navigation and strict single-route RAM-only isolation for
/// `safety_sensitive: true` workflows.
GoRouter buildCivicRouter({
  required CivicRegistryBundle bundle,
  required CivicThemeController themeController,
  required CivicExternalLauncher launcher,
  String? asOfOverride,
  String initialLocation = '/',
}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return CivicShell(
            location: state.uri.path,
            themeController: themeController,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => ListenableBuilder(
              listenable: themeController,
              builder: (context, _) => HomeScreen(
                bundle: bundle,
                jurisdiction: themeController.activeJurisdiction,
                onSelectJurisdiction: themeController.setJurisdiction,
                onSelectWorkflow: (wf) =>
                    context.go('/workflow/${wf.workflowId}'),
                onOpenBridges: () => context.go('/bridges'),
                onOpenHelpers: () => context.go('/helpers'),
              ),
            ),
          ),
          GoRoute(
            path: '/workflow/:workflowId',
            builder: (context, state) {
              final id = state.pathParameters['workflowId'] ?? '';
              final wf = bundle.workflowById(id);
              if (wf == null) {
                return ListenableBuilder(
                  listenable: themeController,
                  builder: (context, _) => HomeScreen(
                    bundle: bundle,
                    jurisdiction: themeController.activeJurisdiction,
                    onSelectJurisdiction: themeController.setJurisdiction,
                    onSelectWorkflow: (w) =>
                        context.go('/workflow/${w.workflowId}'),
                    onOpenBridges: () => context.go('/bridges'),
                    onOpenHelpers: () => context.go('/helpers'),
                  ),
                );
              }
              void openInternalPath(String rawPath) {
                final clean = rawPath.replaceAll(RegExp(r'^/+|/+$'), '');
                if (clean == 'bridges' || clean.endsWith('/bridges')) {
                  final prefix = clean.split('/').first;
                  final targetJurisdiction =
                      JurisdictionRegistry.bySlugPrefix[prefix];
                  if (clean.endsWith('/bridges') &&
                      targetJurisdiction != null) {
                    themeController.setJurisdiction(targetJurisdiction);
                  }
                  context.go('/bridges');
                  return;
                }
                if (clean == 'helpers' || clean.endsWith('/helpers')) {
                  final prefix = clean.split('/').first;
                  final targetJurisdiction =
                      JurisdictionRegistry.bySlugPrefix[prefix];
                  if (clean.endsWith('/helpers') &&
                      targetJurisdiction != null) {
                    themeController.setJurisdiction(targetJurisdiction);
                  }
                  context.go('/helpers');
                  return;
                }
                for (final target in bundle.workflows) {
                  if (clean == target.slug ||
                      clean.startsWith('${target.slug}/')) {
                    themeController.setJurisdiction(
                      JurisdictionRegistry.resolve(target.jurisdiction),
                    );
                    if (!target.safetySensitive &&
                        clean.length > target.slug.length + 1) {
                      final rest = clean.substring(target.slug.length + 1);
                      context.go(
                        Uri(
                          path: '/workflow/${target.workflowId}',
                          queryParameters: {'path': rest},
                        ).toString(),
                      );
                    } else {
                      context.go('/workflow/${target.workflowId}');
                    }
                    return;
                  }
                }
                context.go('/');
              }

              if (wf.safetySensitive) {
                return SafetyWorkflowScreen(
                  onOpenInternalPath: openInternalPath,
                  workflow: wf,
                  bridgesById: bundle.bridgesById,
                  forms: bundle.forms,
                  launcher: launcher,
                  asOfOverride: asOfOverride,
                  onBackToTopics: () => context.go('/'),
                  onOpenBridge: (bridgeId) {
                    themeController.setJurisdiction(
                      JurisdictionRegistry.resolve(wf.jurisdiction),
                    );
                    context.go('/bridges?highlight=$bridgeId');
                  },
                  onQuickExit: () {
                    // Wipe RAM vault + theme + state + clipboard + navigation back to neutral front door and open weather.gov
                    VaultMemoryStore.instance.wipe();
                    themeController.resetInMemory();
                    Clipboard.setData(const ClipboardData(text: ''));
                    context.go('/');
                    // Fire-and-forget external launch so UI exits immediately.
                    launcher.openUrl(context, defaultQuickExitUri.toString());
                  },
                );
              }
              final rawSubpath = state.uri.queryParameters['path'] ?? '';
              final pathSegments = [
                for (final seg in rawSubpath.split('/'))
                  if (seg.isNotEmpty) seg,
              ];
              return TriageScreen(
                workflow: wf,
                bridgesById: bundle.bridgesById,
                forms: bundle.forms,
                launcher: launcher,
                asOfOverride: asOfOverride,
                initialPathSegments: pathSegments,
                onBackToTopics: () => context.go('/'),
                onOpenBridge: (bridgeId) {
                  themeController.setJurisdiction(
                    JurisdictionRegistry.resolve(wf.jurisdiction),
                  );
                  context.go('/bridges?highlight=$bridgeId');
                },
                onOpenInternalPath: openInternalPath,
              );
            },
          ),
          GoRoute(
            path: '/bridges',
            builder: (context, state) => ListenableBuilder(
              listenable: themeController,
              builder: (context, _) => BridgesScreen(
                bundle: bundle,
                jurisdiction: themeController.activeJurisdiction,
                onSelectJurisdiction: themeController.setJurisdiction,
                launcher: launcher,
                highlightedBridgeId: state.uri.queryParameters['highlight'],
                asOfOverride: asOfOverride,
              ),
            ),
          ),
          GoRoute(
            path: '/open',
            builder: (context, state) =>
                OpenRulesScreen(bundle: bundle, launcher: launcher),
          ),
          GoRoute(
            path: '/helpers',
            builder: (context, state) => ListenableBuilder(
              listenable: themeController,
              builder: (context, _) => HelpersScreen(
                bundle: bundle,
                jurisdiction: themeController.activeJurisdiction,
                onSelectJurisdiction: themeController.setJurisdiction,
                launcher: launcher,
              ),
            ),
          ),
          GoRoute(
            path: '/about',
            builder: (context, state) =>
                AboutScreen(launcher: launcher, buildId: bundle.registryDigest),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => CivicShell(
      location: '/',
      themeController: themeController,
      child: ListenableBuilder(
        listenable: themeController,
        builder: (context, _) => HomeScreen(
          bundle: bundle,
          jurisdiction: themeController.activeJurisdiction,
          onSelectJurisdiction: themeController.setJurisdiction,
          onSelectWorkflow: (wf) => context.go('/workflow/${wf.workflowId}'),
          onOpenBridges: () => context.go('/bridges'),
          onOpenHelpers: () => context.go('/helpers'),
        ),
      ),
    ),
  );
}
