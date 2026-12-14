/// Where the moments of an analysis project come from: a YouTube video, or a match tagged live
/// without one (it can be linked to a video later).
enum AnalysisKind { youtube, live }

/// `LinkedMoments.sourceType`: the instant of a [youtubeSourceType] mark is a video position, the
/// one of a [liveSourceType] mark is match time (milliseconds since the first kickoff).
const youtubeSourceType = 'youtube';
const liveSourceType = 'live';

/// Project ids.
String youtubeProjectId(String videoId) => 'yt:$videoId';
String liveProjectId(String uuid) => 'live:$uuid';
