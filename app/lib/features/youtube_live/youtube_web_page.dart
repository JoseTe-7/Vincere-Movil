import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation_leading.dart';
import '../../app/responsive_scaffold.dart';
import '../../app/ui_kit.dart';
import '../../l10n/app_localizations.dart';
import '../analysis/analysis_providers.dart';
import '../library/library_providers.dart';
import 'youtube_project_list.dart';
import 'youtube_projects.dart';
import 'youtube_url.dart';

/// Marking entry: paste a link to open its project, or continue a saved one. It is `/youtube` where
/// videos can be marked but not captured (the Web App), and "mark a video" on Android.
class YoutubeWebPage extends ConsumerStatefulWidget {
  const YoutubeWebPage({super.key});

  @override
  ConsumerState<YoutubeWebPage> createState() => _YoutubeWebPageState();
}

class _YoutubeWebPageState extends ConsumerState<YoutubeWebPage> {
  final _link = TextEditingController();
  String? _linkError;
  bool _opening = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_opening) return;
    final l10n = AppLocalizations.of(context);
    final id = youtubeVideoId(_link.text);
    if (id == null) {
      setState(() => _linkError = l10n.webYtInvalidLink);
      return;
    }
    setState(() => _linkError = null);
    _opening = true;
    final repo = ref.read(analysisRepositoryProvider);
    final projectId = await projectIdForVideo(repo == null ? null : ref.read(libraryDatabaseProvider), id);
    _opening = false;
    if (!mounted) return;
    if (await repo?.project(projectId) != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.ytpAlreadyExists)));
    }
    if (!mounted) return;
    _link.clear();
    openYoutubeProject(context, projectId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ResponsiveScaffold(
      currentPath: '/youtube',
      child: Scaffold(
        appBar: AppBar(
          leading: const VincereNavigationLeading(),
          leadingWidth: 104,
          title: const Text('YouTube'),
        ),
        body: SafeArea(
          child: WideContentFrame(
            maxWidth: 720,
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(
                    key: const ValueKey('web-yt-link'),
                    controller: _link,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => _load(),
                    decoration: InputDecoration(
                      labelText: l10n.webYtLinkLabel,
                      hintText: 'https://youtu.be/…',
                      errorText: _linkError,
                      errorMaxLines: 3,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(kControlRadius)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const ValueKey('web-yt-load'),
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                    onPressed: _load,
                    child: Text(l10n.webYtLoad),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
                child: Text(
                  l10n.webYtIntroBody,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              const YoutubeProjectList(),
            ]),
          ),
        ),
      ),
    );
  }
}
