import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../playlists/clip_filter.dart';
import '../teams/team_catalog.dart';
import 'csv_writer.dart';
import 'export_rows.dart';
import 'file_delivery.dart';
import 'sportscode_xml_writer.dart';

enum DataExportFormat { csv, xml }

/// Flattens library clips (in the order given) into export rows.
List<ExportRow> exportRowsFromClips(
  List<LibraryClip> clips, {
  Map<String, String> teamNames = const {},
  String collection = '',
}) {
  return [
    for (final c in clips)
      () {
        final clip = c.entry.clip;
        final trimmed = clip.trimStartMs != null && clip.trimEndMs != null && clip.trimEndMs! > clip.trimStartMs!
            ? clip.trimEndMs! - clip.trimStartMs!
            : null;
        final durationMs = trimmed ?? clip.durationMs ?? 0;
        final offsetMs = clip.requestedAt.difference(c.session.startedAt).inMilliseconds;
        return ExportRow(
          clipId: clip.id,
          session: c.session.name,
          sessionDate: c.session.startedAt,
          team: teamNames[c.teamId] ?? '',
          startSeconds: (offsetMs < 0 ? 0 : offsetMs) / 1000,
          durationSeconds: durationMs / 1000,
          // `labels` holds the localized names of `tags`, in the same order.
          tags: [
            for (var i = 0; i < c.tags.length; i++)
              ExportTag(name: c.labels.elementAtOrNull(i) ?? c.tags[i].name ?? '', color: c.tags[i].color),
          ],
          player: c.playerName ?? '',
          number: c.playerNumber,
          rating: c.rating?.label ?? '',
          note: (clip.notes ?? '').trim(),
          collection: collection,
        );
      }(),
  ];
}

/// Builds the file for [clips] and hands it over ([fileDeliveryProvider]).
/// Shows a progress SnackBar meanwhile and an error SnackBar when it fails.
Future<void> exportClipData(
  BuildContext context,
  WidgetRef ref, {
  required String name,
  required List<LibraryClip> clips,
  required DataExportFormat format,
  String collection = '',
}) async {
  final repository = ref.read(teamRepositoryProvider);
  await _export(context, ref, name: name, format: format, rows: () async {
    final teams = {for (final t in await TeamCatalog.load(repo: repository)) t.id: t.name};
    return exportRowsFromClips(clips, teamNames: teams, collection: collection);
  });
}

/// Like [exportClipData] for rows that do not come from library clips.
Future<void> exportRows(
  BuildContext context,
  WidgetRef ref, {
  required String name,
  required List<ExportRow> rows,
  required DataExportFormat format,
}) =>
    _export(context, ref, name: name, format: format, rows: () async => rows);

Future<void> _export(
  BuildContext context,
  WidgetRef ref, {
  required String name,
  required DataExportFormat format,
  required Future<List<ExportRow>> Function() rows,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final language = Localizations.localeOf(context).languageCode;
  final deliver = ref.read(fileDeliveryProvider);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      duration: const Duration(minutes: 1),
      content: Row(children: [
        const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        const SizedBox(width: 12),
        Expanded(child: Text(l10n.dataExportPreparing)),
      ]),
    ));
  try {
    final list = await rows();
    final isCsv = format == DataExportFormat.csv;
    final fileName = exportFileName(name, DateTime.now(), isCsv ? 'csv' : 'xml');
    final bytes = isCsv
        ? csvBytes(buildCsv(list, separator: csvSeparatorFor(language)))
        : utf8.encode(buildSportscodeXml(
            list,
            untaggedCode: l10n.dataExportUntagged,
            groupPlayer: l10n.dataExportGroupPlayer,
            groupRating: l10n.dataExportGroupRating,
            groupNote: l10n.dataExportGroupNote,
            groupSession: l10n.dataExportGroupSession,
            groupTeam: l10n.dataExportGroupTeam,
            groupPeriod: l10n.ytxFilterPeriod,
          ));
    messenger.hideCurrentSnackBar();
    await deliver(fileName, bytes, isCsv ? 'text/csv' : 'application/xml');
  } catch (e) {
    debugPrint('Data export failed: $e');
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.dataExportFailed)));
  }
}

/// Overflow menu with "Export data CSV" and "Export XML (Sportscode)". [loadClips] resolves the
/// clips lazily (in the order to export); the menu is disabled when [enabled] is false.
class DataExportMenuButton extends ConsumerWidget {
  const DataExportMenuButton({
    super.key,
    required this.name,
    required this.loadClips,
    this.collection = '',
    this.enabled = true,
  });

  final String name;
  final Future<List<LibraryClip>> Function(WidgetRef ref) loadClips;
  final String collection;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<DataExportFormat>(
      key: const ValueKey('data-export-menu'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      enabled: enabled,
      tooltip: l10n.dataExportCsv,
      icon: const Icon(Icons.table_chart_outlined),
      onSelected: (format) async {
        final clips = await loadClips(ref);
        if (!context.mounted) return;
        if (clips.isEmpty) return;
        await exportClipData(context, ref, name: name, clips: clips, format: format, collection: collection);
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          key: const ValueKey('data-export-csv'),
          value: DataExportFormat.csv,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: Text(l10n.dataExportCsv),
          ),
        ),
        PopupMenuItem(
          key: const ValueKey('data-export-xml'),
          value: DataExportFormat.xml,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.code),
            title: Text(l10n.dataExportXml),
          ),
        ),
      ],
    );
  }
}
