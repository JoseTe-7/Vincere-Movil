import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/navigation_leading.dart';
import 'package:vincere_handball/app/ui_kit.dart';

import '../club/club_providers.dart';
import '../club/club_role.dart';
import '../club/club_labels.dart';
import '../club/team_directory.dart';
import '../cloud_sync/sync_providers.dart';
import '../../l10n/app_localizations.dart';
import 'active_team_provider.dart';
import 'team_catalog.dart';
import 'team_repository.dart';
import '../viewer/clips/clip_intro_config.dart';

/// Gestión local de equipos, categorías de jugadores, dorsales y ejercicios.
/// Los datos se guardan en SharedPreferences para que la pantalla funcione offline.
class TeamsPage extends ConsumerStatefulWidget {
  const TeamsPage({super.key});

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const TeamsPage());

  @override
  ConsumerState<TeamsPage> createState() => _TeamsPageState();
}

class _TeamsPageState extends ConsumerState<TeamsPage> with SingleTickerProviderStateMixin {
  AppLocalizations get _l => AppLocalizations.of(context);
  static const _storageKey = 'vincerehandball.teams.v1';
  static const _defaultPlayerCategory = 'Jugadores';
  static const _defaultExercises = [
    'Lanzamiento en apoyo',
    'Lanzamiento en suspensión',
    'Finta y lanzamiento',
    'Contraataque',
    'Siete metros',
  ];

  late final TabController _tabs;
  List<_Team> _teams = [];
  bool _loading = true;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this)..addListener(_onTabChanged);
    _load();
  }

  void _onTabChanged() {
    if (mounted && !_tabs.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _teams = decoded.map((e) => _Team.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {
        _teams = [];
      }
    }
    final repo = ref.read(teamRepositoryProvider);
    if (repo != null) {
      try {
        await _mergeStoredTeams(repo);
      } catch (error) {
        debugPrint('Could not read the stored teams: $error');
      }
    }
    if (mounted) {
      setState(() {
        _loading = false;
        final active = ref.read(activeTeamIdProvider);
        _selectedId ??= _shownTeams.any((t) => t.id == active)
            ? active
            : (_shownTeams.isEmpty ? null : _shownTeams.first.id);
      });
    }
    // Persist the one-time migration from the previous team/player JSON format.
    if (raw != null && _teams.isNotEmpty) await _save();
  }

  /// The stored teams (library database) decide which teams exist, their name and category; the
  /// SharedPreferences list supplies players and exercises. Teams only found in the list are added
  /// to the database (self-healing, idempotent) so nothing is lost; teams only in the database get
  /// the default catalogue.
  Future<void> _mergeStoredTeams(TeamRepository repo) async {
    final stored = await repo.all();
    final byId = {for (final t in _teams) t.id: t};
    final merged = <_Team>[];
    for (final s in stored) {
      final team = byId.remove(s.id) ?? _newTeam(s.id, s.name);
      team.name = s.name;
      team.category = s.category;
      team.gender = s.gender;
      merged.add(team);
    }
    if (byId.isNotEmpty) {
      await repo.importMissing([for (final t in byId.values) TeamSummary(id: t.id, name: t.name, category: t.category, gender: t.gender)]);
      merged.addAll(byId.values);
    }
    _teams = merged;
  }

  _Team _newTeam(String teamId, String name, {String? category}) => _Team(
        id: teamId,
        name: name,
        category: category,
        categories: [_NamedCategory(id: '${teamId}_players', name: _defaultPlayerCategory)],
        players: [],
        exerciseCategories: [],
        exercises: [
          for (var i = 0; i < _defaultExercises.length; i++)
            _Exercise(id: '${teamId}_exercise_$i', name: _defaultExercises[i]),
        ],
      );

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_teams.map((e) => e.toJson()).toList()));
    if (mounted) ref.read(localDataRevisionProvider.notifier).bump();
  }

  /// The teams the active coach may see (see [visibleTeamIdsProvider]); `_teams` keeps all of them
  /// so saving never drops the ones hidden from this profile.
  List<_Team> get _shownTeams {
    final visible = ref.read(visibleTeamIdsProvider);
    return visible == null ? _teams : [for (final t in _teams) if (visible.contains(t.id)) t];
  }

  _Team? get _selected {
    for (final team in _shownTeams) {
      if (team.id == _selectedId) return team;
    }
    return null;
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  String _normalise(String value) => value.trim().toLowerCase();

  bool _nameExists(Iterable<String> names, String name, {String? except}) {
    final normalizedName = _normalise(name);
    final normalizedExcept = except == null ? null : _normalise(except);
    return names.any((candidate) {
      final normalizedCandidate = _normalise(candidate);
      return normalizedCandidate == normalizedName && normalizedCandidate != normalizedExcept;
    });
  }

  Future<String?> _askName({required String title, String initial = '', String? label}) async {
    // Keep input state inside the dialog subtree. Disposing a controller immediately
    // after showDialog completes can happen before the reverse route animation unmounts
    // its TextField, leaving a live inherited dependency during deactivation.
    var input = initial;
    final value = await showAppSheet<String>(
      context,
      builder: (sheetContext) => FormSheetBody(
        title: title,
        actionLabel: _l.libraryDialogSave,
        onSubmit: () => Navigator.pop(sheetContext, input.trim()),
        child: TextFormField(
          initialValue: initial,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 40,
          decoration: InputDecoration(labelText: label ?? _l.viewerTagName),
          onChanged: (text) => input = text,
          onFieldSubmitted: (text) => Navigator.pop(sheetContext, text.trim()),
        ),
      ),
    );
    final clean = value?.trim();
    return clean == null || clean.isEmpty ? null : clean;
  }

  Future<bool> _confirm({required String title, required String message, String? action}) async {
    return showConfirmDialog(context, title: title, message: message, confirmLabel: action ?? _l.l10nFixDelete, danger: true);
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Creates a team with the default catalogue, assigns it to the coach when needed and makes it the
  /// selected (and globally active) team.
  Future<_Team> _createTeam(String name, {String? category, String? gender}) async {
    final teamId = _newId();
    final team = _newTeam(teamId, name, category: category)..gender = gender;
    await ref.read(teamRepositoryProvider)?.create(
          id: teamId,
          name: name,
          category: category,
          gender: gender,
          clubId: ref.read(clubScopeProvider).clubId,
        );
    // A coach who is not a club administrator would not see the team they just created.
    final scope = ref.read(clubScopeProvider);
    if (scope.restricted && !scope.isClubAdmin && scope.clubId != null && scope.coachId != null) {
      await ref.read(clubRepositoryProvider).assign(
            clubId: scope.clubId!,
            coachId: scope.coachId!,
            teamId: team.id,
            role: scope.primaryRole ?? ClubRole.headCoach,
          );
    }
    if (mounted) {
      setState(() {
        _teams.add(team);
        _selectedId = team.id;
      });
    } else {
      _teams.add(team);
    }
    await _save();
    await ref.read(activeTeamIdProvider.notifier).select(team.id);
    return team;
  }

  void _selectTeam(String? id) {
    setState(() => _selectedId = id);
    ref.read(activeTeamIdProvider.notifier).select(id);
  }

  Future<void> _editTeam([_Team? existing]) async {
    final input = await _askTeam(existing);
    if (input == null) return;
    final name = input.name;
    final category = input.category.isEmpty ? null : input.category;
    final gender = input.gender;
    if (_nameExists(_teams.map((e) => e.name), name, except: existing?.name)) {
      _notice(_l.l10nFixTeamsNameExists);
      return;
    }
    if (existing == null) {
      await _createTeam(name, category: category, gender: gender);
      return;
    }
    await ref.read(teamRepositoryProvider)?.update(existing.id, name: name, category: category, gender: gender);
    setState(() {
      existing.name = name;
      existing.category = category;
      existing.gender = gender;
    });
    await _save();
  }

  /// Name and optional category of a team, in one sheet.
  Future<({String name, String category, String? gender})?> _askTeam(_Team? existing) async {
    final l10n = _l;
    var name = existing?.name ?? '';
    var category = existing?.category ?? '';
    var gender = existing?.gender;
    final result = await showAppSheet<({String name, String category, String? gender})>(
      context,
      builder: (sheetContext) => FormSheetBody(
        title: existing == null ? l10n.l10nFixTeamsNew : l10n.l10nFixTeamsEdit,
        actionLabel: l10n.libraryDialogSave,
        onSubmit: () => Navigator.pop(sheetContext, (name: name.trim(), category: category.trim(), gender: gender)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              maxLength: 40,
              decoration: InputDecoration(labelText: l10n.clubTeamNameLabel),
              onChanged: (text) => name = text,
            ),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: category,
              textCapitalization: TextCapitalization.words,
              maxLength: 30,
              decoration: InputDecoration(
                labelText: l10n.clubTeamCategoryLabel,
                hintText: l10n.clubTeamCategoryHint,
              ),
              onChanged: (text) => category = text,
              onFieldSubmitted: (_) => Navigator.pop(sheetContext, (name: name.trim(), category: category.trim(), gender: gender)),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: StatefulBuilder(
                builder: (context, setChipState) => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(l10n.clubGenderLabel, style: Theme.of(context).textTheme.labelLarge),
                    for (final g in TeamGender.values)
                      ChoiceChip(
                        key: ValueKey('team-gender-$g'),
                        label: Text(clubGenderName(l10n, g)),
                        selected: gender == g,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (on) => setChipState(() => gender = on ? g : null),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (result == null || result.name.isEmpty) return null;
    return result;
  }

  Future<void> _configureIntro(String key, String title) async {
    final initial = await ClipIntroRepository.load(key);
    if (!mounted) return;
    final config = await showClipIntroConfigDialog(context, title: title, initial: initial);
    if (config == null || !mounted) return;
    await ClipIntroRepository.save(key, config);
    _notice(_l.l10nFixTeamsIntroSaved);
  }

  Future<void> _removeIntro(String key, String title) async {
    if (await ClipIntroRepository.load(key) == null) {
      _notice(_l.l10nFixTeamsIntroNone(title));
      return;
    }
    final ok = await _confirm(
      title: _l.l10nFixTeamsIntroRemove,
      message: _l.l10nFixTeamsIntroRemoveConfirm(title),
      action: _l.l10nFixTeamsIntroRemove,
    );
    if (!ok || !mounted) return;
    await ClipIntroRepository.remove(key);
    _notice(_l.l10nFixTeamsIntroRemoved);
  }

  Future<void> _deleteTeam(_Team team) async {
    final ok = await _confirm(
      title: _l.l10nFixTeamsDelete,
      message: _l.l10nFixTeamsDeleteConfirm(team.name, team.players.length, team.exercises.length),
    );
    if (!ok) return;
    setState(() {
      _teams.removeWhere((e) => e.id == team.id);
      _selectedId = _shownTeams.isEmpty ? null : _shownTeams.first.id;
    });
    await ref.read(activeTeamIdProvider.notifier).select(_selectedId);
    await ref.read(teamRepositoryProvider)?.delete(team.id);
    await ClipIntroRepository.remove(ClipIntroRepository.teamKey(team.id));
    for (final player in team.players) {
      await ClipIntroRepository.remove(ClipIntroRepository.playerKey(team.id, player.id));
    }
    await _save();
  }

  Future<void> _manageCategories({required bool exercises}) async {
    final team = _selected;
    if (team == null) return;
    List<_NamedCategory> categories() => exercises ? team.exerciseCategories : team.categories;
    await showAppSheet<void>(
      context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => FormSheetBody(
          title: exercises ? _l.l10nFixTeamsExerciseCategories : _l.l10nFixTeamsPlayerCategories,
          actionLabel: _l.viewerTagPanelClose,
          onSubmit: () => Navigator.pop(dialogContext),
          child: SizedBox(
            height: 340,
            child: Column(
              children: [
                Expanded(
                  child: categories().isEmpty
                      ? Center(child: Text(_l.l10nFixTeamsNoCategories))
                      : ListView.separated(
                          itemCount: categories().length,
                          separatorBuilder: (_, _) => const SizedBox.shrink(),
                          itemBuilder: (context, index) {
                            final category = categories()[index];
                            return AppListRow(
                              title: category.name,
                              divider: index < categories().length - 1,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: _l.l10nFixRename,
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () async {
                                      final name = await _askName(title: _l.l10nFixTeamsRenameCategory, initial: category.name);
                                      if (name == null) return;
                                      if (_nameExists(categories().map((c) => c.name), name, except: category.name)) {
                                        _notice(_l.l10nFixTeamsCategoryExists);
                                        return;
                                      }
                                      setState(() => category.name = name);
                                      await _save();
                                      setDialogState(() {});
                                    },
                                  ),
                                  IconButton(
                                    tooltip: _l.l10nFixTeamsDeleteCategory,
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () async {
                                      final ok = await _confirm(
                                        title: _l.l10nFixTeamsDeleteCategory,
                                        message: _l.l10nFixTeamsDeleteCategoryBody(category.name),
                                      );
                                      if (!ok) return;
                                      setState(() {
                                        if (exercises) {
                                          team.exerciseCategories.removeWhere((c) => c.id == category.id);
                                          for (final exercise in team.exercises) {
                                            if (exercise.categoryId == category.id) exercise.categoryId = null;
                                          }
                                        } else {
                                          team.categories.removeWhere((c) => c.id == category.id);
                                          for (final player in team.players) {
                                            if (player.categoryId == category.id) player.categoryId = null;
                                          }
                                        }
                                      });
                                      await _save();
                                      setDialogState(() {});
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      final name = await _askName(
                        title: exercises ? _l.l10nFixTeamsNewExerciseCategory : _l.l10nFixTeamsNewPlayerCategory,
                        label: _l.l10nFixTeamsCategoryName,
                      );
                      if (name == null) return;
                      if (_nameExists(categories().map((c) => c.name), name)) {
                        _notice(_l.l10nFixTeamsCategoryExists);
                        return;
                      }
                      setState(() => categories().add(_NamedCategory(id: _newId(), name: name)));
                      await _save();
                      setDialogState(() {});
                    },
                    icon: const Icon(Icons.add),
                    label: Text(_l.l10nFixTeamsAddCategory),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editPlayer([_Player? existing]) async {
    final team = _selected;
    if (team == null) return;
    var playerName = existing?.name ?? '';
    var playerNumber = existing?.number.toString() ?? '';
    final formKey = GlobalKey<FormState>();
    String categorySelection;
    if (existing == null) {
      categorySelection = team.categories.isNotEmpty ? team.categories.first.id : '';
    } else {
      categorySelection = team.categories.any((c) => c.id == existing.categoryId) ? existing.categoryId! : '';
    }
    final result = await showAppSheet<_PlayerDraft>(
      context,
      builder: (dialogContext) => FormSheetBody(
        title: existing == null ? _l.l10nFixTeamsAddPlayer : _l.l10nFixTeamsEditPlayer,
        actionLabel: _l.libraryDialogSave,
        onSubmit: () {
          if (formKey.currentState!.validate()) {
            Navigator.pop(
              dialogContext,
              _PlayerDraft(
                playerName.trim(),
                int.parse(playerNumber.trim()),
                categorySelection.isEmpty ? null : categorySelection,
              ),
            );
          }
        },
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: playerName,
                onChanged: (value) => playerName = value,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                maxLength: 40,
                decoration: InputDecoration(labelText: _l.l10nFixTeamsPlayerName),
                validator: (value) {
                  final name = (value ?? '').trim();
                  if (name.isEmpty) return _l.l10nFixTeamsEnterName;
                  if (_nameExists(team.players.map((p) => p.name), name, except: existing?.name)) {
                    return _l.l10nFixTeamsPlayerExists;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: playerNumber,
                onChanged: (value) => playerNumber = value,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: _l.l10nFixTeamsJerseyLabel),
                validator: (value) {
                  final number = int.tryParse((value ?? '').trim());
                  if (number == null || number < 0 || number > 99) return _l.l10nFixTeamsJerseyRange;
                  if (team.players.any((p) => p.number == number && p.id != existing?.id)) return _l.l10nFixTeamsJerseyTaken;
                  return null;
                },
              ),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setPickerState) => PickerField<String>(
                  key: const ValueKey('category-picker'),
                  label: _l.l10nFixTeamsCategory,
                  noneLabel: _l.l10nFixTeamsNoCategory,
                  selected: categorySelection.isEmpty ? null : categorySelection,
                  items: [for (final category in team.categories) PickerItem(value: category.id, label: category.name)],
                  onChanged: (value) => setPickerState(() => categorySelection = value ?? ''),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result == null) return;
    setState(() {
      if (existing == null) {
        team.players.add(_Player(id: _newId(), name: result.name, number: result.number, categoryId: result.categoryId));
      } else {
        existing
          ..name = result.name
          ..number = result.number
          ..categoryId = result.categoryId;
      }
      team.players.sort((a, b) => a.number.compareTo(b.number));
    });
    await _save();
  }


  Future<void> _deletePlayer(_Player player) async {
    final team = _selected;
    if (team == null) return;
    final ok = await _confirm(title: _l.l10nFixTeamsDeletePlayer, message: _l.l10nFixTeamsDeletePlayerConfirm(player.name));
    if (!ok) return;
    setState(() => team.players.removeWhere((p) => p.id == player.id));
    await ClipIntroRepository.remove(ClipIntroRepository.playerKey(team.id, player.id));
    await _save();
  }

  Future<void> _editExercise([_Exercise? existing]) async {
    final team = _selected;
    if (team == null) return;
    var exerciseName = existing?.name ?? '';
    final formKey = GlobalKey<FormState>();
    String categorySelection = team.exerciseCategories.any((c) => c.id == existing?.categoryId) ? existing!.categoryId! : '';
    final result = await showAppSheet<_ExerciseDraft>(
      context,
      builder: (dialogContext) => FormSheetBody(
        title: existing == null ? _l.l10nFixTeamsAddExercise : _l.l10nFixTeamsEditExercise,
        actionLabel: _l.libraryDialogSave,
        onSubmit: () {
          if (formKey.currentState!.validate()) {
            Navigator.pop(dialogContext, _ExerciseDraft(exerciseName.trim(), categorySelection.isEmpty ? null : categorySelection));
          }
        },
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: exerciseName,
                onChanged: (value) => exerciseName = value,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 40,
                decoration: InputDecoration(labelText: _l.l10nFixTeamsExerciseName),
                validator: (value) {
                  final name = (value ?? '').trim();
                  if (name.isEmpty) return _l.l10nFixTeamsEnterName;
                  if (_nameExists(team.exercises.map((e) => e.name), name, except: existing?.name)) {
                    return _l.l10nFixTeamsExerciseExists;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setPickerState) => PickerField<String>(
                  key: const ValueKey('category-picker'),
                  label: _l.l10nFixTeamsCategory,
                  noneLabel: _l.l10nFixTeamsNoCategory,
                  selected: categorySelection.isEmpty ? null : categorySelection,
                  items: [for (final category in team.exerciseCategories) PickerItem(value: category.id, label: category.name)],
                  onChanged: (value) => setPickerState(() => categorySelection = value ?? ''),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result == null) return;
    setState(() {
      if (existing == null) {
        team.exercises.add(_Exercise(id: _newId(), name: result.name, categoryId: result.categoryId));
      } else {
        existing
          ..name = result.name
          ..categoryId = result.categoryId;
      }
    });
    await _save();
  }

  Future<void> _deleteExercise(_Exercise exercise) async {
    final team = _selected;
    if (team == null) return;
    final ok = await _confirm(title: _l.l10nFixTeamsDeleteExercise, message: _l.l10nFixTeamsDeleteExerciseConfirm(exercise.name));
    if (!ok) return;
    setState(() => team.exercises.removeWhere((e) => e.id == exercise.id));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(visibleTeamIdsProvider); // rebuild when the active profile (and so its teams) changes
    // A sync changed the teams or their players: read them again, or the next save would undo it.
    ref.listen(syncAppliedProvider, (_, _) => _load());
    // The scope is closed while the club loads: pick again once teams become visible.
    if (!_loading && _selected == null) {
      final active = ref.read(activeTeamIdProvider);
      _selectedId = _shownTeams.any((t) => t.id == active) ? active : _shownTeams.firstOrNull?.id;
    }
    final selected = _selected;
    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: Text(_l.navTeams),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(icon: const Icon(Icons.groups_outlined), text: _l.l10nFixTeamsTabPlayers),
            Tab(icon: const Icon(Icons.sports_handball), text: _l.l10nFixTeamsTabExercises),
          ],
        ),
      ),
      floatingActionButton: selected == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _tabs.index == 0 ? _editPlayer() : _editExercise(),
              icon: Icon(_tabs.index == 0 ? Icons.person_add_alt_1 : Icons.add_task),
              label: Text(_tabs.index == 0 ? _l.l10nFixTeamsPlayer : _l.l10nFixTeamsExercise),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _teamSelector(),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      _playersTab(selected),
                      _exercisesTab(selected),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(_l.l10nFixTeamsLocalOnly, style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ),
    );
  }

  Widget _teamSelector() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: _shownTeams.isEmpty
                  ? Text(_l.l10nFixTeamsCreateToStart, style: const TextStyle(fontWeight: FontWeight.w600))
                  : PickerField<String>(
                      key: const ValueKey('team-picker'),
                      label: _l.libraryTeam,
                      title: _l.navActiveTeam,
                      searchable: true,
                      selected: _selectedId,
                      items: [for (final team in _shownTeams) PickerItem(value: team.id, label: team.category == null ? team.name : '${team.name} · ${team.category}')],
                      createLabel: _l.l10nFixTeamsNew,
                      onCreate: (query) async {
                        final name = query.trim().isEmpty
                            ? await _askName(title: _l.l10nFixTeamsNew, label: _l.clubTeamNameLabel)
                            : query.trim();
                        if (name == null || name.isEmpty) return null;
                        if (_nameExists(_teams.map((e) => e.name), name)) {
                          _notice(_l.l10nFixTeamsNameExists);
                          return null;
                        }
                        return (await _createTeam(name)).id;
                      },
                      onChanged: (id) {
                        if (id != null) _selectTeam(id);
                      },
                    ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(tooltip: _l.l10nFixTeamsNew, onPressed: () => _editTeam(), icon: const Icon(Icons.add)),
            PopupMenuButton<String>(
              tooltip: _l.l10nFixTeamsOptions,
              enabled: _selected != null,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kControlRadius + 2)),
              onSelected: (value) {
                final team = _selected;
                if (team == null) return;
                if (value == 'edit') _editTeam(team);
                if (value == 'intro') _configureIntro(ClipIntroRepository.teamKey(team.id), _l.l10nFixTeamsIntroOfTeam(team.name));
                if (value == 'remove_intro') _removeIntro(ClipIntroRepository.teamKey(team.id), _l.l10nFixTeamsTheTeam(team.name));
                if (value == 'delete') _deleteTeam(team);
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: ListTile(leading: const Icon(Icons.edit_outlined), title: Text(_l.l10nFixTeamsEdit), contentPadding: EdgeInsets.zero)),
                PopupMenuItem(value: 'intro', child: ListTile(leading: const Icon(Icons.movie_filter_outlined), title: Text(_l.l10nFixTeamsIntroConfigure), contentPadding: EdgeInsets.zero)),
                PopupMenuItem(value: 'remove_intro', child: ListTile(leading: const Icon(Icons.videocam_off_outlined), title: Text(_l.l10nFixTeamsIntroRemoveAssigned), contentPadding: EdgeInsets.zero)),
                PopupMenuItem(value: 'delete', child: ListTile(leading: const Icon(Icons.delete_outline), title: Text(_l.l10nFixTeamsDelete), contentPadding: EdgeInsets.zero)),
              ],
            ),
          ],
        ),
      );

  Widget _summaryBar(String summary, bool exercises) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 8, 0),
        child: Row(
          children: [
            Expanded(child: Text(summary, style: Theme.of(context).textTheme.bodySmall)),
            TextButton.icon(
              onPressed: () => _manageCategories(exercises: exercises),
              icon: const Icon(Icons.category_outlined),
              label: Text(_l.l10nFixTeamsCategories),
            ),
          ],
        ),
      );

  Widget _rowMenu({
    required List<(String, String, IconData)> entries,
    required ValueChanged<String> onSelected,
  }) =>
      PopupMenuButton<String>(
        tooltip: _l.l10nFixOptions,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kControlRadius + 2)),
        onSelected: onSelected,
        itemBuilder: (_) => [
          for (final e in entries)
            PopupMenuItem(value: e.$1, child: ListTile(leading: Icon(e.$3), title: Text(e.$2), contentPadding: EdgeInsets.zero)),
        ],
      );

  Widget _playersTab(_Team? team) {
    if (team == null) {
      return Center(
        child: FilledButton.icon(onPressed: () => _editTeam(), icon: const Icon(Icons.add), label: Text(_l.l10nFixTeamsCreate)),
      );
    }
    final categorized = team.players.where((p) => p.categoryId != null).length;
    return Column(
      children: [
        _summaryBar(_l.l10nFixTeamsPlayersSummary(team.players.length, categorized), false),
        Expanded(
          child: team.players.isEmpty
              ? Center(child: Text(_l.l10nFixTeamsPlayersEmpty))
              : ListView(
                  padding: const EdgeInsets.only(bottom: 88),
                  children: [
                    for (final category in team.categories) ..._playerGroup(team, category.id, category.name),
                    if (team.players.any((p) => p.categoryId == null)) ..._playerGroup(team, null, _l.l10nFixTeamsNoCategory),
                  ],
                ),
        ),
      ],
    );
  }

  List<Widget> _playerGroup(_Team team, String? categoryId, String title) {
    final players = team.players.where((p) => p.categoryId == categoryId).toList()..sort((a, b) => a.number.compareTo(b.number));
    return [
      SectionHeader.editorial(
        title,
        trailing: Text(_l.l10nFixTeamsPlayerCount(players.length), style: Theme.of(context).textTheme.bodySmall),
      ),
      if (players.isEmpty) AppListRow(title: _l.l10nFixTeamsNoPlayersInCategory, divider: false),
      for (var i = 0; i < players.length; i++)
        AppListRow(
          key: ValueKey('player-${players[i].id}'),
          icon: Icons.person_outline,
          title: players[i].name,
          subtitle: _l.l10nFixTeamsJersey(players[i].number),
          divider: i < players.length - 1,
          onTap: () => _editPlayer(players[i]),
          trailing: _rowMenu(
            entries: [
              ('intro', _l.l10nFixTeamsIntroConfigure, Icons.movie_filter_outlined),
              ('remove_intro', _l.l10nFixTeamsIntroRemoveAssigned, Icons.videocam_off_outlined),
              ('edit', _l.l10nFixEdit, Icons.edit_outlined),
              ('delete', _l.l10nFixDelete, Icons.delete_outline),
            ],
            onSelected: (value) {
              final player = players[i];
              if (value == 'edit') _editPlayer(player);
              if (value == 'intro') _configureIntro(ClipIntroRepository.playerKey(team.id, player.id), _l.l10nFixTeamsIntroOfPlayer(player.name));
              if (value == 'remove_intro') _removeIntro(ClipIntroRepository.playerKey(team.id, player.id), _l.l10nFixTeamsThePlayer(player.name));
              if (value == 'delete') _deletePlayer(player);
            },
          ),
        ),
    ];
  }

  Widget _exercisesTab(_Team? team) {
    if (team == null) {
      return Center(child: Text(_l.l10nFixTeamsExercisesNoTeam));
    }
    return Column(
      children: [
        _summaryBar(_l.l10nFixTeamsExercisesSummary(team.exercises.length), true),
        Expanded(
          child: team.exercises.isEmpty
              ? Center(child: Text(_l.l10nFixTeamsExercisesEmpty))
              : ListView(
                  padding: const EdgeInsets.only(bottom: 88),
                  children: [
                    for (final category in team.exerciseCategories) ..._exerciseGroup(team, category.id, category.name),
                    if (team.exercises.any((e) => e.categoryId == null) || team.exerciseCategories.isEmpty)
                      ..._exerciseGroup(team, null, _l.l10nFixTeamsNoCategory),
                  ],
                ),
        ),
      ],
    );
  }

  List<Widget> _exerciseGroup(_Team team, String? categoryId, String title) {
    final exercises = team.exercises.where((e) => e.categoryId == categoryId).toList();
    return [
      SectionHeader.editorial(
        title,
        trailing: Text(_l.l10nFixTeamsExerciseCount(exercises.length), style: Theme.of(context).textTheme.bodySmall),
      ),
      if (exercises.isEmpty) AppListRow(title: _l.l10nFixTeamsNoExercisesInCategory, divider: false),
      for (var i = 0; i < exercises.length; i++)
        AppListRow(
          key: ValueKey('exercise-${exercises[i].id}'),
          icon: Icons.sports_handball,
          title: exercises[i].name,
          divider: i < exercises.length - 1,
          onTap: () => _editExercise(exercises[i]),
          trailing: _rowMenu(
            entries: [
              ('edit', _l.l10nFixEdit, Icons.edit_outlined),
              ('delete', _l.l10nFixDelete, Icons.delete_outline),
            ],
            onSelected: (value) {
              if (value == 'edit') _editExercise(exercises[i]);
              if (value == 'delete') _deleteExercise(exercises[i]);
            },
          ),
        ),
    ];
  }
}

class _Team {
  _Team({
    required this.id,
    required this.name,
    this.category,
    required this.categories,
    required this.players,
    required this.exerciseCategories,
    required this.exercises,
  });

  final String id;
  String name;

  /// Age/level category of the team (stored in the database; mirrored here so the list stays complete).
  String? category;

  /// `male`, `female`, `mixed` or null (stored in the database).
  String? gender;
  final List<_NamedCategory> categories;
  final List<_Player> players;
  final List<_NamedCategory> exerciseCategories;
  final List<_Exercise> exercises;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (category != null) 'category': category,
        'categories': categories.map((category) => category.toJson()).toList(),
        'players': players.map((player) => player.toJson()).toList(),
        'exerciseCategories': exerciseCategories.map((category) => category.toJson()).toList(),
        'exercises': exercises.map((exercise) => exercise.toJson()).toList(),
      };

  factory _Team.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final hadCategories = json['categories'] is List;
    final rawCategories = json['categories'] as List<dynamic>?;
    final categories = rawCategories == null
        ? <_NamedCategory>[_NamedCategory(id: '${id}_players_default', name: 'Jugadores')]
        : rawCategories.map((value) => _NamedCategory.fromJson(value as Map<String, dynamic>)).toList();

    final rawPlayers = json['players'] as List<dynamic>? ?? [];
    final players = rawPlayers.map((value) => _Player.fromJson(value as Map<String, dynamic>)).toList();
    if (!hadCategories && categories.isNotEmpty) {
      for (final player in players) {
        player.categoryId ??= categories.first.id;
      }
    }

    final rawExercises = json['exercises'] as List<dynamic>?;
    final exercises = rawExercises == null
        ? [
            for (var index = 0; index < _TeamsPageState._defaultExercises.length; index++)
              _Exercise(
                id: '${id}_exercise_migrated_$index',
                name: _TeamsPageState._defaultExercises[index],
              ),
          ]
        : rawExercises.map((value) => _Exercise.fromJson(value as Map<String, dynamic>)).toList();

    return _Team(
      id: id,
      name: json['name'] as String,
      category: json['category'] is String ? json['category'] as String : null,
      categories: categories,
      players: players,
      exerciseCategories: (json['exerciseCategories'] as List<dynamic>? ?? [])
          .map((value) => _NamedCategory.fromJson(value as Map<String, dynamic>))
          .toList(),
      exercises: exercises,
    );
  }
}

class _NamedCategory {
  _NamedCategory({required this.id, required this.name});
  final String id;
  String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
  factory _NamedCategory.fromJson(Map<String, dynamic> json) => _NamedCategory(id: json['id'] as String, name: json['name'] as String);
}

class _Player {
  _Player({required this.id, required this.name, required this.number, this.categoryId});
  final String id;
  String name;
  int number;
  String? categoryId;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'number': number, 'categoryId': categoryId};
  factory _Player.fromJson(Map<String, dynamic> json) => _Player(
        id: json['id'] as String,
        name: json['name'] as String,
        number: json['number'] as int,
        categoryId: json['categoryId'] as String?,
      );
}

class _Exercise {
  _Exercise({required this.id, required this.name, this.categoryId});
  final String id;
  String name;
  String? categoryId;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'categoryId': categoryId};
  factory _Exercise.fromJson(Map<String, dynamic> json) => _Exercise(
        id: json['id'] as String,
        name: json['name'] as String,
        categoryId: json['categoryId'] as String?,
      );
}

class _PlayerDraft {
  const _PlayerDraft(this.name, this.number, this.categoryId);
  final String name;
  final int number;
  final String? categoryId;
}

class _ExerciseDraft {
  const _ExerciseDraft(this.name, this.categoryId);
  final String name;
  final String? categoryId;
}
