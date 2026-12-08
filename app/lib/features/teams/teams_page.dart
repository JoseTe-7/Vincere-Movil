import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../club/club_providers.dart';
import '../club/club_role.dart';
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
    if (mounted) {
      setState(() {
        _loading = false;
        _selectedId ??= _shownTeams.isEmpty ? null : _shownTeams.first.id;
      });
    }
    // Persist the one-time migration from the previous team/player JSON format.
    if (raw != null && _teams.isNotEmpty) await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_teams.map((e) => e.toJson()).toList()));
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

  Future<String?> _askName({required String title, String initial = '', String label = 'Nombre'}) async {
    // Keep input state inside the dialog subtree. Disposing a controller immediately
    // after showDialog completes can happen before the reverse route animation unmounts
    // its TextField, leaving a live inherited dependency during deactivation.
    var input = initial;
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: initial,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 40,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          onChanged: (text) => input = text,
          onFieldSubmitted: (text) => Navigator.pop(dialogContext, text.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, input.trim()), child: const Text('Guardar')),
        ],
      ),
    );
    final clean = value?.trim();
    return clean == null || clean.isEmpty ? null : clean;
  }

  Future<bool> _confirm({required String title, required String message, String action = 'Eliminar'}) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(action)),
            ],
          ),
        ) ??
        false;
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editTeam([_Team? existing]) async {
    final name = await _askName(
      title: existing == null ? 'Nuevo equipo' : 'Editar equipo',
      initial: existing?.name ?? '',
      label: 'Nombre del equipo',
    );
    if (name == null) return;
    if (_nameExists(_teams.map((e) => e.name), name, except: existing?.name)) {
      _notice('Ya existe un equipo con ese nombre.');
      return;
    }
    if (existing == null) {
      final teamId = _newId();
      final team = _Team(
        id: teamId,
        name: name,
        categories: [_NamedCategory(id: '${teamId}_players', name: _defaultPlayerCategory)],
        players: [],
        exerciseCategories: [],
        exercises: [
          for (var i = 0; i < _defaultExercises.length; i++)
            _Exercise(id: '${teamId}_exercise_$i', name: _defaultExercises[i]),
        ],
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
      setState(() {
        _teams.add(team);
        _selectedId = team.id;
      });
    } else {
      setState(() => existing.name = name);
    }
    await _save();
  }

  Future<void> _configureIntro(String key, String title) async {
    final initial = await ClipIntroRepository.load(key);
    if (!mounted) return;
    final config = await showClipIntroConfigDialog(context, title: title, initial: initial);
    if (config == null || !mounted) return;
    await ClipIntroRepository.save(key, config);
    _notice('Intro guardada. Se aplicará automáticamente al exportar.');
  }

  Future<void> _removeIntro(String key, String title) async {
    if (await ClipIntroRepository.load(key) == null) {
      _notice('No hay ninguna intro configurada para $title.');
      return;
    }
    final ok = await _confirm(
      title: 'Quitar intro',
      message: '¿Eliminar la intro asignada a $title? Se aplicará el siguiente nivel disponible (equipo o general).',
      action: 'Quitar intro',
    );
    if (!ok || !mounted) return;
    await ClipIntroRepository.remove(key);
    _notice('Intro eliminada. Se aplicará el siguiente nivel de la jerarquía.');
  }

  Future<void> _deleteTeam(_Team team) async {
    final ok = await _confirm(
      title: 'Eliminar equipo',
      message: '¿Eliminar «${team.name}», sus ${team.players.length} jugadores y sus ${team.exercises.length} ejercicios?',
    );
    if (!ok) return;
    setState(() {
      _teams.removeWhere((e) => e.id == team.id);
      _selectedId = _shownTeams.isEmpty ? null : _shownTeams.first.id;
    });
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
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(exercises ? 'Categorías de ejercicios' : 'Categorías de jugadores'),
          content: SizedBox(
            width: 420,
            height: 340,
            child: Column(
              children: [
                Expanded(
                  child: categories().isEmpty
                      ? const Center(child: Text('Todavía no hay categorías.'))
                      : ListView.separated(
                          itemCount: categories().length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final category = categories()[index];
                            return ListTile(
                              dense: true,
                              title: Text(category.name),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Renombrar',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () async {
                                      final name = await _askName(title: 'Renombrar categoría', initial: category.name);
                                      if (name == null) return;
                                      if (_nameExists(categories().map((c) => c.name), name, except: category.name)) {
                                        _notice('Ya existe una categoría con ese nombre.');
                                        return;
                                      }
                                      setState(() => category.name = name);
                                      await _save();
                                      setDialogState(() {});
                                    },
                                  ),
                                  IconButton(
                                    tooltip: 'Eliminar categoría',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () async {
                                      final ok = await _confirm(
                                        title: 'Eliminar categoría',
                                        message: 'Los elementos de «${category.name}» se conservarán como «Sin categoría».',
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
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      final name = await _askName(
                        title: exercises ? 'Nueva categoría de ejercicios' : 'Nueva categoría de jugadores',
                        label: 'Nombre de la categoría',
                      );
                      if (name == null) return;
                      if (_nameExists(categories().map((c) => c.name), name)) {
                        _notice('Ya existe una categoría con ese nombre.');
                        return;
                      }
                      setState(() => categories().add(_NamedCategory(id: _newId(), name: name)));
                      await _save();
                      setDialogState(() {});
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Añadir categoría'),
                  ),
                ),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cerrar'))],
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
    final result = await showDialog<_PlayerDraft>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'Añadir jugador' : 'Editar jugador'),
        content: Form(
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
                decoration: const InputDecoration(labelText: 'Nombre del jugador'),
                validator: (value) {
                  final name = (value ?? '').trim();
                  if (name.isEmpty) return 'Escribe un nombre';
                  if (_nameExists(team.players.map((p) => p.name), name, except: existing?.name)) {
                    return 'Ya existe un jugador con ese nombre';
                  }
                  return null;
                },
              ),
              TextFormField(
                initialValue: playerNumber,
                onChanged: (value) => playerNumber = value,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Dorsal (0–99)'),
                validator: (value) {
                  final number = int.tryParse((value ?? '').trim());
                  if (number == null || number < 0 || number > 99) return 'Introduce un dorsal entre 0 y 99';
                  if (team.players.any((p) => p.number == number && p.id != existing?.id)) return 'Ese dorsal ya está asignado';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setDropdownState) => DropdownButtonFormField<String>(
                  initialValue: categorySelection,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Sin categoría')),
                    for (final category in team.categories)
                      DropdownMenuItem(value: category.id, child: Text(category.name, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (value) => setDropdownState(() => categorySelection = value ?? ''),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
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
            child: const Text('Guardar'),
          ),
        ],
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
    final ok = await _confirm(title: 'Eliminar jugador', message: '¿Eliminar a ${player.name}?');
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
    final result = await showDialog<_ExerciseDraft>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'Añadir ejercicio' : 'Editar ejercicio'),
        content: Form(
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
                decoration: const InputDecoration(labelText: 'Nombre del ejercicio'),
                validator: (value) {
                  final name = (value ?? '').trim();
                  if (name.isEmpty) return 'Escribe un nombre';
                  if (_nameExists(team.exercises.map((e) => e.name), name, except: existing?.name)) {
                    return 'Ya existe un ejercicio con ese nombre';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setDropdownState) => DropdownButtonFormField<String>(
                  initialValue: categorySelection,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Sin categoría')),
                    for (final category in team.exerciseCategories)
                      DropdownMenuItem(value: category.id, child: Text(category.name, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (value) => setDropdownState(() => categorySelection = value ?? ''),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, _ExerciseDraft(exerciseName.trim(), categorySelection.isEmpty ? null : categorySelection));
              }
            },
            child: const Text('Guardar'),
          ),
        ],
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
    final ok = await _confirm(title: 'Eliminar ejercicio', message: '¿Eliminar «${exercise.name}» del catálogo?');
    if (!ok) return;
    setState(() => team.exercises.removeWhere((e) => e.id == exercise.id));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(visibleTeamIdsProvider); // rebuild when the active profile (and so its teams) changes
    if (_selectedId != null && _selected == null) _selectedId = _shownTeams.firstOrNull?.id;
    final selected = _selected;
    return Scaffold(
      appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,
        title: const Text('Equipos y jugadores'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(icon: Icon(Icons.groups_outlined), text: 'Jugadores'),
            Tab(icon: Icon(Icons.sports_handball), text: 'Ejercicios'),
          ],
        ),
      ),
      floatingActionButton: selected == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _tabs.index == 0 ? _editPlayer() : _editExercise(),
              icon: Icon(_tabs.index == 0 ? Icons.person_add_alt_1 : Icons.add_task),
              label: Text(_tabs.index == 0 ? 'Jugador' : 'Ejercicio'),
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
                  child: Text('Guardado local en esta tablet · Sin Internet', style: Theme.of(context).textTheme.bodySmall),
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
                  ? const Text('Crea un equipo para empezar', style: TextStyle(fontWeight: FontWeight.w600))
                  : DropdownButtonFormField<String>(
                      initialValue: _selectedId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Equipo', border: OutlineInputBorder(), isDense: true),
                      items: _shownTeams.map((team) => DropdownMenuItem(value: team.id, child: Text(team.name, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (id) => setState(() => _selectedId = id),
                    ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(tooltip: 'Nuevo equipo', onPressed: () => _editTeam(), icon: const Icon(Icons.add)),
            PopupMenuButton<String>(
              tooltip: 'Opciones del equipo',
              enabled: _selected != null,
              onSelected: (value) {
                final team = _selected;
                if (team == null) return;
                if (value == 'edit') _editTeam(team);
                if (value == 'intro') _configureIntro(ClipIntroRepository.teamKey(team.id), 'Intro del equipo · ${team.name}');
                if (value == 'remove_intro') _removeIntro(ClipIntroRepository.teamKey(team.id), 'el equipo ${team.name}');
                if (value == 'delete') _deleteTeam(team);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Editar equipo'), contentPadding: EdgeInsets.zero)),
                PopupMenuItem(value: 'intro', child: ListTile(leading: Icon(Icons.movie_filter_outlined), title: Text('Configurar intro'), contentPadding: EdgeInsets.zero)),
                PopupMenuItem(value: 'remove_intro', child: ListTile(leading: Icon(Icons.videocam_off_outlined), title: Text('Quitar intro asignada'), contentPadding: EdgeInsets.zero)),
                PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Eliminar equipo'), contentPadding: EdgeInsets.zero)),
              ],
            ),
          ],
        ),
      );

  Widget _playersTab(_Team? team) {
    if (team == null) {
      return Center(
        child: FilledButton.icon(onPressed: () => _editTeam(), icon: const Icon(Icons.add), label: const Text('Crear equipo')),
      );
    }
    final categorized = team.players.where((p) => p.categoryId != null).length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 8, 4),
          child: Row(
            children: [
              Expanded(child: Text('${team.players.length} jugadores · $categorized clasificados', style: Theme.of(context).textTheme.bodySmall)),
              TextButton.icon(
                onPressed: () => _manageCategories(exercises: false),
                icon: const Icon(Icons.category_outlined),
                label: const Text('Categorías'),
              ),
            ],
          ),
        ),
        Expanded(
          child: team.players.isEmpty
              ? const Center(child: Text('Añade jugadores y organízalos por categorías.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 88),
                  children: [
                    for (final category in team.categories)
                      _playerGroup(team, category.id, category.name),
                    if (team.players.any((p) => p.categoryId == null)) _playerGroup(team, null, 'Sin categoría'),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _playerGroup(_Team team, String? categoryId, String title) {
    final players = team.players.where((p) => p.categoryId == categoryId).toList()..sort((a, b) => a.number.compareTo(b.number));
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey('players-${team.id}-${categoryId ?? 'none'}'),
        initiallyExpanded: true,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${players.length} ${players.length == 1 ? 'jugador' : 'jugadores'}'),
        children: [
          if (players.isEmpty)
            const ListTile(dense: true, title: Text('Sin jugadores en esta categoría')),
          for (final player in players)
            ListTile(
              leading: CircleAvatar(child: Text(player.number.toString(), style: const TextStyle(fontWeight: FontWeight.bold))),
              title: Text(player.name),
              subtitle: Text('Dorsal ${player.number}'),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') _editPlayer(player);
                  if (value == 'intro') _configureIntro(ClipIntroRepository.playerKey(team.id, player.id), 'Intro del jugador · ${player.name}');
                  if (value == 'remove_intro') _removeIntro(ClipIntroRepository.playerKey(team.id, player.id), 'el jugador ${player.name}');
                  if (value == 'delete') _deletePlayer(player);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'intro', child: ListTile(leading: Icon(Icons.movie_filter_outlined), title: Text('Configurar intro'), contentPadding: EdgeInsets.zero)),
                  PopupMenuItem(value: 'remove_intro', child: ListTile(leading: Icon(Icons.videocam_off_outlined), title: Text('Quitar intro asignada'), contentPadding: EdgeInsets.zero)),
                  PopupMenuItem(value: 'edit', child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Editar'), contentPadding: EdgeInsets.zero)),
                  PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Eliminar'), contentPadding: EdgeInsets.zero)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _exercisesTab(_Team? team) {
    if (team == null) {
      return const Center(child: Text('Crea un equipo para configurar su catálogo de ejercicios.'));
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 8, 4),
          child: Row(
            children: [
              Expanded(child: Text('${team.exercises.length} ejercicios en el catálogo', style: Theme.of(context).textTheme.bodySmall)),
              TextButton.icon(
                onPressed: () => _manageCategories(exercises: true),
                icon: const Icon(Icons.category_outlined),
                label: const Text('Categorías'),
              ),
            ],
          ),
        ),
        Expanded(
          child: team.exercises.isEmpty
              ? const Center(child: Text('El catálogo está vacío. Añade el primer ejercicio.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 88),
                  children: [
                    for (final category in team.exerciseCategories)
                      _exerciseGroup(team, category.id, category.name),
                    if (team.exercises.any((e) => e.categoryId == null) || team.exerciseCategories.isEmpty)
                      _exerciseGroup(team, null, 'Sin categoría'),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _exerciseGroup(_Team team, String? categoryId, String title) {
    final exercises = team.exercises.where((e) => e.categoryId == categoryId).toList();
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey('exercises-${team.id}-${categoryId ?? 'none'}'),
        initiallyExpanded: true,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${exercises.length} ${exercises.length == 1 ? 'ejercicio' : 'ejercicios'}'),
        children: [
          if (exercises.isEmpty) const ListTile(dense: true, title: Text('Sin ejercicios en esta categoría')),
          for (final exercise in exercises)
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.sports_handball)),
              title: Text(exercise.name),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') _editExercise(exercise);
                  if (value == 'delete') _deleteExercise(exercise);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Editar')),
                  PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Team {
  _Team({
    required this.id,
    required this.name,
    required this.categories,
    required this.players,
    required this.exerciseCategories,
    required this.exercises,
  });

  final String id;
  String name;
  final List<_NamedCategory> categories;
  final List<_Player> players;
  final List<_NamedCategory> exerciseCategories;
  final List<_Exercise> exercises;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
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
