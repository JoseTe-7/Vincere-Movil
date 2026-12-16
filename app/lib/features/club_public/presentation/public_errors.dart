import '../../../l10n/app_localizations.dart';
import '../domain/club_publish_repository.dart';

/// The localized sentence for a failed public-library operation.
String clubPublicErrorMessage(AppLocalizations l10n, Object error) {
  final kind = error is ClubPublicException ? error.kind : ClubPublicErrorKind.unknown;
  return switch (kind) {
    ClubPublicErrorKind.notLinked => l10n.clubPublicErrNotLinked,
    ClubPublicErrorKind.notConnected => l10n.clubPublicErrNotConnected,
    ClubPublicErrorKind.noPermission => error is ClubPublicException && error.teamName != null
        ? l10n.clubLayoutNoTeamAccess(error.teamName!)
        : l10n.clubPublicErrNoPermission,
    ClubPublicErrorKind.offline => l10n.clubPublicErrOffline,
    ClubPublicErrorKind.notFound => l10n.clubPublicErrNotFound,
    ClubPublicErrorKind.corrupted => l10n.clubPublicErrCorrupted,
    ClubPublicErrorKind.notAllowed => l10n.clubPublicErrNotAllowed,
    ClubPublicErrorKind.unknown => l10n.clubPublicErrUnknown,
  };
}
