import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vincere_handball/features/profile/cloud_auth.dart';
import 'package:vincere_handball/features/profile/google_gateway.dart';

const fileScope = 'https://www.googleapis.com/auth/drive.file';
const fullScope = 'https://www.googleapis.com/auth/drive';
const ana = CloudAccount(id: '1', email: 'ana@club.es', displayName: 'Ana Ruiz');

class FakeGateway implements GoogleGateway {
  FakeGateway({this.requiresGesture = false, this.isConfigured = true});

  @override
  final bool requiresGesture;
  @override
  final bool isConfigured;
  @override
  bool hasUser = false;

  /// What lightweight restore and the account picker return.
  CloudAccount? previous;
  CloudAccount chosen = ana;

  /// Tokens available without UI, by scope.
  final cache = <String, String>{};

  /// Every consent screen shown.
  final prompts = <String>[];
  final cleared = <String>[];
  var authentications = 0;
  var restores = 0;
  var _issued = 0;
  Object? promptError;

  /// Android hands out a fresh token silently after the cache is cleared; the web does not.
  bool silentRenewal = false;
  final events = StreamController<CloudAccount>.broadcast();

  @override
  Stream<CloudAccount> get signIns => events.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<CloudAccount?> restore() async {
    restores++;
    if (previous != null) hasUser = true;
    return previous;
  }

  @override
  Future<CloudAccount> authenticate(List<String> scopeHint) async {
    authentications++;
    hasUser = true;
    return chosen;
  }

  @override
  Future<String?> cachedToken(List<String> scopes) async => cache[scopes.single];

  @override
  Future<String> requestToken(List<String> scopes) async {
    prompts.add(scopes.single);
    if (promptError != null) throw promptError!;
    return cache[scopes.single] = 'token-${++_issued}';
  }

  @override
  Future<void> clearToken(String token) async {
    cleared.add(token);
    for (final entry in cache.entries.toList()) {
      if (entry.value != token) continue;
      if (silentRenewal) {
        cache[entry.key] = 'token-${++_issued}';
      } else {
        cache.remove(entry.key);
      }
    }
  }

  @override
  Future<void> signOut() async {
    hasUser = false;
    cache.clear();
  }
}

/// Drive's `about`, used to verify a fresh grant.
MockClient aboutClient({String email = 'ana@club.es', int status = 200}) => MockClient(
  (_) async => http.Response(jsonEncode({'user': {'emailAddress': email}}), status),
);
