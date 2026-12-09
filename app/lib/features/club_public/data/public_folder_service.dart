import '../../library/data/library_database.dart';
import '../domain/club_publish_repository.dart';
import 'public_storage.dart';

/// Links the club to its shared Drive folder.
///
/// The flow with no backend and no club code of its own: the club administrator creates or picks the
/// folder and shares it in Drive with the other coaches' Google accounts; the folder link (or its id,
/// shown as the "club code") is what the other coaches paste to link the same folder on their device.
class PublicFolderService {
  PublicFolderService({required LibraryDatabase db, required PublicStorage storage})
      : _db = db,
        _storage = storage;

  final LibraryDatabase _db;
  final PublicStorage _storage;

  /// The folder id inside a Drive link (`.../folders/<id>?usp=sharing`, `...?id=<id>`) or the id itself.
  static String? parseFolderId(String input) {
    final text = input.trim();
    if (text.isEmpty) return null;
    final inPath = RegExp(r'/folders/([A-Za-z0-9_-]{10,})').firstMatch(text);
    if (inPath != null) return inPath.group(1);
    final inQuery = RegExp(r'[?&]id=([A-Za-z0-9_-]{10,})').firstMatch(text);
    if (inQuery != null) return inQuery.group(1);
    if (RegExp(r'^[A-Za-z0-9_-]{10,}$').hasMatch(text)) return text;
    return null;
  }

  /// Links the folder named by a link or id. Fails (nothing saved) when it cannot be read.
  Future<PublicFile> linkFromInput(String clubId, String input) async {
    final id = parseFolderId(input);
    if (id == null) throw const ClubPublicException(ClubPublicErrorKind.notFound, 'invalid-folder-link');
    return linkExisting(clubId, id);
  }

  Future<PublicFile> linkExisting(String clubId, String folderId, {String? knownName}) async {
    final info = await _storage.folderInfo(folderId);
    await _db.setPublicFolder(clubId, folderId: info.id, folderName: info.name.isEmpty ? knownName : info.name);
    return info;
  }

  /// Creates a new folder in the account's Drive and links it.
  Future<PublicFile> createAndLink(String clubId, String name) async {
    final folder = await _storage.createRootFolder(name.trim());
    await _db.setPublicFolder(clubId, folderId: folder.id, folderName: folder.name);
    return folder;
  }

  Future<void> unlink(String clubId) => _db.setPublicFolder(clubId, folderId: null, folderName: null);
}
