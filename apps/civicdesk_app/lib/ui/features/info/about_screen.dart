import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/civic_theme.dart';
import '../../core/widgets/civic_icon.dart';
import '../../core/widgets/external_link_launcher.dart';

/// Plain-language About, Privacy, and Steward transparency screen.
class AboutScreen extends StatelessWidget {
  const AboutScreen({required this.launcher, required this.buildId, super.key});

  final CivicExternalLauncher launcher;
  final String buildId;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    const steward = JurisdictionRegistry.steward;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            'About ${steward.siteName}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  headingLevel: 2,
                  child: Text(
                    'Independent, not legal advice',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${steward.siteName} is an independent public-interest project. '
                  'It is not run or endorsed by any government agency or court '
                  'and does not provide legal advice. Every step links directly '
                  'to official statutes, rules, and agency forms.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  headingLevel: 2,
                  child: Text(
                    'Built for privacy on shared devices',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'This app runs 100% offline on your device with no accounts, '
                  'no cookies, no analytics, no location permissions, and zero '
                  'saved history. Theme choices and triage answers live only in '
                  'temporary memory and clear when you close the app.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  headingLevel: 2,
                  child: Text(
                    'Why we rebuilt & public changelog',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${steward.siteName} rebuilt from scratch around the '
                  'Searchlight Institute 4-pillar open-rules blueprint so '
                  'multi-state statutory changes, 2027 federal cutovers, and '
                  'counter proof rules are verified by automated scenario tests.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const Key('open-rebuild-note-btn'),
                  onPressed: () => launcher.openUrl(
                    context,
                    '${steward.siteOrigin}/about/rebuild/',
                  ),
                  icon: CivicIcon(
                    'book',
                    size: 17,
                    color: palette.accentPrimary,
                  ),
                  label: const Text('Read rebuild note & changelog'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  headingLevel: 2,
                  child: Text(
                    'Steward & corrections',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Maintained by ${steward.stewardName}. Spot an outdated rule '
                  'or broken link? Send a correction directly or open an issue '
                  'on GitHub. Offline bundle: $buildId.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => launcher.openUrl(
                        context,
                        'mailto:${steward.stewardEmail}',
                      ),
                      icon: CivicIcon(
                        'help',
                        size: 17,
                        color: palette.accentPrimary,
                      ),
                      label: Text(steward.stewardEmail),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          launcher.openUrl(context, steward.repoUrl),
                      icon: CivicIcon(
                        'external',
                        size: 17,
                        color: palette.accentPrimary,
                      ),
                      label: const Text('GitHub repository'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
