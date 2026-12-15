/// Where the moments of an analysis project come from: a YouTube video, or a match tagged live
/// without one (it can be linked to a video later).
enum AnalysisKind { youtube, live }

/// How the video of a live project was recorded: without cuts ([single], the anchor of the first
/// period places every mark) or with cuts ([perPeriod], one anchor per period). Stored by name.
enum VideoSyncMode { single, perPeriod }

/// `LinkedMoments.sourceType`: the instant of a [youtubeSourceType] mark is a video position, the
/// one of a [liveSourceType] mark is match time (milliseconds since the first kickoff).
const youtubeSourceType = 'youtube';
const liveSourceType = 'live';

/// Project ids.
String youtubeProjectId(String videoId) => 'yt:$videoId';
String liveProjectId(String uuid) => 'live:$uuid';
