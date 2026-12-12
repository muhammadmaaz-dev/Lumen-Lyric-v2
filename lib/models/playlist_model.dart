class PlaylistModel {
  final String id;
  final String name;
  final List<int> songIds;
  final List<String> videoIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  PlaylistModel({
    required this.id,
    required this.name,
    required this.songIds,
    this.videoIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  int get songCount => songIds.length;
  int get videoCount => videoIds.length;
  int get itemCount => songIds.length + videoIds.length;

  String get itemCountLabel {
    if (songCount > 0 && videoCount > 0) {
      return '$songCount ${songCount == 1 ? 'Song' : 'Songs'} • $videoCount ${videoCount == 1 ? 'Video' : 'Videos'}';
    }
    if (videoCount > 0) {
      return '$videoCount ${videoCount == 1 ? 'Video' : 'Videos'}';
    }
    return '$songCount ${songCount == 1 ? 'Song' : 'Songs'}';
  }

  PlaylistModel copyWith({
    String? id,
    String? name,
    List<int>? songIds,
    List<String>? videoIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      songIds: songIds ?? List<int>.from(this.songIds),
      videoIds: videoIds ?? List<String>.from(this.videoIds),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'songIds': songIds,
      'videoIds': videoIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory PlaylistModel.fromJson(Map<String, dynamic> json) {
    return PlaylistModel(
      id: json['id'] as String,
      name: json['name'] as String,
      songIds: List<int>.from(json['songIds'] as List? ?? const []),
      videoIds: List<String>.from(json['videoIds'] as List? ?? const []),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  factory PlaylistModel.create({required String name}) {
    final now = DateTime.now();
    return PlaylistModel(
      id: now.millisecondsSinceEpoch.toString(),
      name: name,
      songIds: const [],
      videoIds: const [],
      createdAt: now,
      updatedAt: now,
    );
  }
}
