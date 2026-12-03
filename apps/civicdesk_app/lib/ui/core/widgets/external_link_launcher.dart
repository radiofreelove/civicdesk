import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

typedef ExternalUrlHandler = Future<bool> Function(Uri uri);

/// Safe external URL / phone / email launcher with clipboard fallback when a
/// platform handler is unavailable (e.g., minimal desktop environments).
class CivicExternalLauncher {
  CivicExternalLauncher({ExternalUrlHandler? handler})
    : _handler = handler ?? _defaultLaunch;

  final ExternalUrlHandler _handler;

  static Future<bool> _defaultLaunch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> openUrl(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return false;
    final launched = await _handler(uri);
    if (!launched && context.mounted) {
      await Clipboard.setData(ClipboardData(text: rawUrl));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Copied link to clipboard: $rawUrl')),
        );
      }
    }
    return launched;
  }
}
