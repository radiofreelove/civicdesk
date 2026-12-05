import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

/// One in-memory file handed to the OS save / share sheet.
class ExportFile {
  const ExportFile({
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  final String name;
  final String mimeType;
  final Uint8List bytes;
}

/// Hands generated PDFs and `.civicbundle` files to the user's own device
/// (save dialog on desktop, system share sheet on mobile / web download) so
/// nothing generated is silently discarded. CivicDesk never uploads them.
///
/// Tests replace [instance] with a fake to avoid platform channels.
abstract class PacketFileExporter {
  const PacketFileExporter();

  static PacketFileExporter instance = const PlatformPacketFileExporter();

  /// Returns `true` when every file was handed off (saved or shared).
  Future<bool> saveFiles(List<ExportFile> files);

  /// Lets the user pick a `.civicbundle` file; returns its bytes or `null`.
  Future<Uint8List?> pickBundleFile();
}

/// Default exporter backed by `file_selector` (desktop) and `share_plus`
/// (Android, iOS, and web download fallback).
class PlatformPacketFileExporter extends PacketFileExporter {
  const PlatformPacketFileExporter();

  bool get _isDesktop =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  @override
  Future<bool> saveFiles(List<ExportFile> files) async {
    if (files.isEmpty) return false;
    if (_isDesktop) {
      for (final f in files) {
        final ext = f.name.contains('.') ? f.name.split('.').last : '';
        final location = await getSaveLocation(
          suggestedName: f.name,
          acceptedTypeGroups: [
            XTypeGroup(
              label: ext.isEmpty ? 'File' : ext.toUpperCase(),
              extensions: ext.isEmpty ? null : [ext],
            ),
          ],
        );
        if (location == null) return false;
        await XFile.fromData(
          f.bytes,
          mimeType: f.mimeType,
          name: f.name,
        ).saveTo(location.path);
      }
      return true;
    }
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [
          for (final f in files)
            XFile.fromData(f.bytes, mimeType: f.mimeType, name: f.name),
        ],
        fileNameOverrides: [for (final f in files) f.name],
        downloadFallbackEnabled: true,
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  @override
  Future<Uint8List?> pickBundleFile() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'CivicDesk bundle',
          extensions: ['civicbundle', 'json'],
          mimeTypes: ['application/json', 'application/octet-stream'],
          uniformTypeIdentifiers: ['public.json', 'public.data'],
        ),
      ],
    );
    if (file == null) return null;
    return file.readAsBytes();
  }
}
