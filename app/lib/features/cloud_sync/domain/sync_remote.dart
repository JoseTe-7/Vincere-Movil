/// Remote side: whole text files with a revision id (Drive's `headRevisionId`).
abstract class SyncRemote {
  /// Null content and revision when the file does not exist yet.
  Future<({String? content, String? revision})> read(String file);
  Future<String?> revision(String file);

  /// Returns the revision this write produced, or null when the server does not say.
  Future<String?> write(String file, String content);
}
