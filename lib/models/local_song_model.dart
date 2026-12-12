class LocalSongModel {
  final int id;
  final String title;
  final String artist;
  final String uri;
  final String albumArt;
  final int duration;
  final bool isLiked;
  final String? artworkUrl;

  LocalSongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.uri,
    required this.albumArt,
    required this.duration,
    this.isLiked = false,
    this.artworkUrl,
  });

  LocalSongModel copyWith({
    int? id,
    String? title,
    String? artist,
    String? uri,
    String? albumArt,
    int? duration,
    bool? isLiked,
    String? artworkUrl,
  }) {
    return LocalSongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      uri: uri ?? this.uri,
      albumArt: albumArt ?? this.albumArt,
      duration: duration ?? this.duration,
      isLiked: isLiked ?? this.isLiked,
      artworkUrl: artworkUrl ?? this.artworkUrl,
    );
  }
}
