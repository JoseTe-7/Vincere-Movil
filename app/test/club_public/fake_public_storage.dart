import 'dart:convert';
import 'dart:io';

import 'package:vincere_handball/features/club_public/data/public_storage.dart';
import 'package:vincere_handball/features/club_public/domain/club_publish_repository.dart';

class _Node {
  _Node({required this.id, required this.name, required this.parent, this.isFolder = false, this.bytes});
  final String id;
  String name;
  final String? parent;
  final bool isFolder;
  List<int>? bytes;
  bool trashed = false;
  String? mime;
  DateTime? modified;
  String? shortcutTo;
  String? webViewLink;
}

/// An in-memory shared folder: the same tree a Drive folder would hold, no network.
class FakePublicStorage implements PublicStorage {
  FakePublicStorage({this.rootId = 'root-folder'}) {
    _nodes[rootId] = _Node(id: rootId, name: 'Club público', parent: null, isFolder: true);
  }

  final String rootId;
  final _nodes = <String, _Node>{};
  var _next = 0;

  /// Errors thrown by the next calls (consumed one per call that reaches the medium).
  final List<ClubPublicException> failures = [];

  /// When set, every call fails with it.
  ClubPublicException? alwaysFail;

  int listCalls = 0;
  int uploadCalls = 0;
  int downloadCalls = 0;

  void _maybeFail() {
    if (alwaysFail != null) throw alwaysFail!;
    if (failures.isNotEmpty) throw failures.removeAt(0);
  }

  String _newId() => 'f${_next++}';

  Iterable<_Node> _children(String parent) => _nodes.values.where((n) => n.parent == parent && !n.trashed);

  /// Names of the live files under `published/<team>/` (test helper).
  List<String> filesIn(String team) {
    final pub = _children(rootId).where((n) => n.name == 'published' && n.isFolder).firstOrNull;
    if (pub == null) return const [];
    final folder = _children(pub.id).where((n) => n.name == team && n.isFolder).firstOrNull;
    if (folder == null) return const [];
    return [for (final n in _children(folder.id)) n.name]..sort();
  }

  /// Every live file name of the whole tree (test helper).
  List<String> allLiveFiles() => [
        for (final n in _nodes.values)
          if (!n.isFolder && !n.trashed) n.name,
      ]..sort();

  String? textOf(String team, String fileName) {
    final pub = _children(rootId).where((n) => n.name == 'published').firstOrNull;
    final folder = pub == null ? null : _children(pub.id).where((n) => n.name == team).firstOrNull;
    final file = folder == null ? null : _children(folder.id).where((n) => n.name == fileName).firstOrNull;
    return file?.bytes == null ? null : utf8.decode(file!.bytes!);
  }

  /// Puts a raw file in `published/<team>/` (to simulate other devices or damaged data).
  void plantFile(String team, String name, List<int> bytes) {
    final pub = _children(rootId).where((n) => n.name == 'published').firstOrNull ??
        (_nodes[_newId()] = _Node(id: 'f${_next - 1}', name: 'published', parent: rootId, isFolder: true));
    final folder = _children(pub.id).where((n) => n.name == team).firstOrNull ??
        (_nodes[_newId()] = _Node(id: 'f${_next - 1}', name: team, parent: pub.id, isFolder: true));
    final id = _newId();
    _nodes[id] = _Node(id: id, name: name, parent: folder.id, bytes: bytes);
  }

  @override
  Future<PublicFile> folderInfo(String folderId) async {
    _maybeFail();
    final n = _nodes[folderId];
    if (n == null || !n.isFolder || n.trashed) throw const ClubPublicException(ClubPublicErrorKind.notFound);
    return PublicFile(id: n.id, name: n.name);
  }

  @override
  Future<PublicFile?> findFolder(String parentId, String name) async {
    _maybeFail();
    final n = _children(parentId).where((c) => c.isFolder && c.name == name).firstOrNull;
    return n == null ? null : PublicFile(id: n.id, name: n.name);
  }

  @override
  Future<PublicFile> ensureFolder(String parentId, String name) async {
    final existing = await findFolder(parentId, name);
    if (existing != null) return existing;
    final id = _newId();
    _nodes[id] = _Node(id: id, name: name, parent: parentId, isFolder: true);
    return PublicFile(id: id, name: name);
  }

  @override
  Future<PublicFile> createRootFolder(String name) async {
    _maybeFail();
    final id = _newId();
    _nodes[id] = _Node(id: id, name: name, parent: null, isFolder: true);
    return PublicFile(id: id, name: name);
  }

  @override
  Future<List<PublicFile>> listFolders(String parentId) async {
    _maybeFail();
    listCalls++;
    return [for (final n in _children(parentId)) if (n.isFolder) PublicFile(id: n.id, name: n.name)];
  }

  @override
  Future<List<PublicFile>> listFiles(String folderId) async {
    _maybeFail();
    listCalls++;
    return [
      for (final n in _children(folderId))
        if (!n.isFolder) PublicFile(id: n.id, name: n.name, sizeBytes: n.bytes?.length),
    ];
  }

  /// Creates a folder under [parentId] (test helper) and returns its id.
  String addFolder(String parentId, String name) {
    final id = _newId();
    _nodes[id] = _Node(id: id, name: name, parent: parentId, isFolder: true);
    return id;
  }

  /// Adds a file under [parentId] (test helper) and returns its id.
  String addFile(String parentId, String name, {String? mime, List<int>? bytes, DateTime? modified, String? webViewLink}) {
    final id = _newId();
    _nodes[id] = _Node(id: id, name: name, parent: parentId, bytes: bytes ?? [1, 2, 3])
      ..mime = mime
      ..modified = modified
      ..webViewLink = webViewLink;
    return id;
  }

  /// A shortcut under [parentId] that resolves to the folder [targetId] (test helper).
  void addFolderShortcut(String parentId, String name, String targetId) {
    final id = _newId();
    _nodes[id] = _Node(id: id, name: name, parent: parentId, isFolder: true)..shortcutTo = targetId;
  }

  /// Page size of [listChildren]; with more children, `listChildren` still returns all of them but
  /// counts a call per page in [pageCalls].
  int pageSize = 1000;
  int pageCalls = 0;
  int childrenCalls = 0;

  /// Folder ids whose listing fails (e.g. a team folder this account may not read).
  final folderFailures = <String, ClubPublicException>{};

  /// Folder ids in the order their listing was requested.
  final listedOrder = <String>[];

  @override
  Future<PublicListing> listChildren(String folderId) async {
    _maybeFail();
    childrenCalls++;
    listedOrder.add(folderId);
    final fail = folderFailures[folderId];
    if (fail != null) throw fail;
    final all = [
      for (final n in _children(folderId))
        PublicFile(
          id: n.shortcutTo ?? n.id,
          name: n.name,
          sizeBytes: n.bytes?.length,
          isFolder: n.isFolder,
          mimeType: n.isFolder ? 'application/vnd.google-apps.folder' : (n.mime ?? 'application/octet-stream'),
          modifiedTime: n.modified,
          webViewLink: n.webViewLink,
        ),
    ];
    pageCalls += (all.length / pageSize).ceil().clamp(1, 1 << 30);
    return PublicListing(all);
  }

  @override
  Future<String> upload({required String path, required String name, required String mimeType, required String parentId}) async {
    _maybeFail();
    uploadCalls++;
    final id = _newId();
    _nodes[id] = _Node(id: id, name: name, parent: parentId, bytes: await File(path).readAsBytes())..mime = mimeType;
    final hook = afterUpload;
    afterUpload = null;
    hook?.call();
    return id;
  }

  @override
  Future<void> download({required String fileId, required String destinationPath}) async {
    _maybeFail();
    downloadCalls++;
    final n = _nodes[fileId];
    if (n == null || n.trashed || n.bytes == null) throw const ClubPublicException(ClubPublicErrorKind.notFound);
    final f = File(destinationPath);
    await f.parent.create(recursive: true);
    await f.writeAsBytes(n.bytes!);
  }

  int readTextCalls = 0;

  /// Runs once, right after the next upload (e.g. another device writing at the same time).
  void Function()? afterUpload;

  /// When set, every [trash] fails with it (Drive: only the owner may trash a file).
  ClubPublicException? trashFail;

  /// Text of every live file called [name] in [folderId] (test helper).
  List<String> textsIn(String folderId, String name) =>
      [for (final n in _children(folderId)) if (n.name == name) utf8.decode(n.bytes!)];

  @override
  Future<String> readText(String fileId) async {
    readTextCalls++;
    _maybeFail();
    final n = _nodes[fileId];
    if (n == null || n.trashed || n.bytes == null) throw const ClubPublicException(ClubPublicErrorKind.notFound);
    return utf8.decode(n.bytes!);
  }

  int authCalls = 0;
  int forcedAuthCalls = 0;
  int readBytesCalls = 0;
  int previewCalls = 0;

  /// Drive-generated previews by video file id (the fallback for clips without a thumbnail).
  final previews = <String, List<int>>{};

  @override
  Uri streamUri(String fileId) => Uri.parse('https://fake.example/files/$fileId?alt=media');

  @override
  Future<Map<String, String>> authHeaders({bool forceRefresh = false}) async {
    _maybeFail();
    authCalls++;
    if (forceRefresh) forcedAuthCalls++;
    return {'Authorization': 'Bearer fake-$authCalls'};
  }

  @override
  Future<List<int>> readBytes(String fileId) async {
    _maybeFail();
    readBytesCalls++;
    final n = _nodes[fileId];
    if (n == null || n.trashed || n.bytes == null) throw const ClubPublicException(ClubPublicErrorKind.notFound);
    return n.bytes!;
  }

  @override
  Future<List<int>?> generatedPreview(String fileId) async {
    _maybeFail();
    previewCalls++;
    return previews[fileId];
  }

  /// File id of a live file of `published/<team>/` (test helper).
  String? idOf(String team, String fileName) {
    final pub = _children(rootId).where((n) => n.name == 'published').firstOrNull;
    final folder = pub == null ? null : _children(pub.id).where((n) => n.name == team).firstOrNull;
    return folder == null ? null : _children(folder.id).where((n) => n.name == fileName).firstOrNull?.id;
  }

  @override
  Future<void> trash(String fileId) async {
    _maybeFail();
    if (trashFail != null) throw trashFail!;
    final n = _nodes[fileId];
    if (n == null) throw const ClubPublicException(ClubPublicErrorKind.notFound);
    n.trashed = true;
  }

  /// Corrupts the stored bytes of the video of [team]/[fileName] (test helper).
  void corrupt(String team, String fileName) {
    final pub = _children(rootId).where((n) => n.name == 'published').first;
    final folder = _children(pub.id).where((n) => n.name == team).first;
    _children(folder.id).where((n) => n.name == fileName).first.bytes = [1, 2, 3];
  }
}
