library altis_media;

/// Canonical private Storage object path builder matching RLS bucket policy `club-media/<club_id>/...`.
abstract final class ClubMediaPaths {
  static const String bucket = 'club-media';
  static const int maxDemoClipSeconds = 15;

  static String exerciseClip({
    required String clubId,
    required String exerciseId,
    String extension = 'mp4',
  }) => '$clubId/exercises/$exerciseId.$extension';
}
