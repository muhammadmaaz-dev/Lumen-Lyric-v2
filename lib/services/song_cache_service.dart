import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicapp/models/local_song_model.dart';

class SongCacheService {
  static final SongCacheService instance = SongCacheService._internal();
  factory SongCacheService() => instance;
  SongCacheService._internal();

  static const String _cacheKey = 'song_cache_v3';
  static const String _cacheTimestampKey = 'song_cache_timestamp_v3';
  static const Duration _cacheExpiry = Duration(hours: 24);

  List<CachedSongEntry>? _memoryCache;

  /// Load local songs from cache for instant UI startup.
  Future<List<LocalSongModel>?> loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final timestampStr = prefs.getString(_cacheTimestampKey);
      if (timestampStr != null) {
        final timestamp = DateTime.tryParse(timestampStr);
        if (timestamp != null &&
            DateTime.now().difference(timestamp) > _cacheExpiry) {
          return null;
        }
      }

      final cacheJson = prefs.getString(_cacheKey);
      if (cacheJson == null || cacheJson.isEmpty) {
        return null;
      }

      final List<dynamic> decoded = jsonDecode(cacheJson);
      _memoryCache = decoded
          .map((e) => CachedSongEntry.fromJson(e as Map<String, dynamic>))
          .toList();

      return _memoryCache!.map((entry) => entry.toLocalSongModel()).toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveToCache(List<LocalSongModel> songs) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final entries = songs
          .map((s) => CachedSongEntry.fromLocalSongModel(s))
          .toList();
      _memoryCache = entries;

      final json = jsonEncode(entries.map((e) => e.toJson()).toList());
      await prefs.setString(_cacheKey, json);
      await prefs.setString(
        _cacheTimestampKey,
        DateTime.now().toIso8601String(),
      );
    } catch (_) {
      // Ignore cache write errors
    }
  }

  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
      await prefs.remove(_cacheTimestampKey);
      _memoryCache = null;
    } catch (_) {
      // Ignore cache clear errors
    }
  }

  void invalidateCache() {
    _memoryCache = null;
  }
}

class CachedSongEntry {
  final int id;
  final String uri;
  final String title;
  final String artist;
  final String album;
  final int duration;
  final bool isLiked;

  CachedSongEntry({
    required this.id,
    required this.uri,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.isLiked,
  });

  factory CachedSongEntry.fromJson(Map<String, dynamic> json) {
    return CachedSongEntry(
      id: json['id'] as int,
      uri: json['uri'] as String,
      title: json['title'] as String? ?? 'Unknown Title',
      artist: json['artist'] as String? ?? 'Unknown Artist',
      album: json['album'] as String? ?? '',
      duration: json['duration'] as int? ?? 0,
      isLiked: json['isLiked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uri': uri,
      'title': title,
      'artist': artist,
      'album': album,
      'duration': duration,
      'isLiked': isLiked,
    };
  }

  factory CachedSongEntry.fromLocalSongModel(LocalSongModel model) {
    return CachedSongEntry(
      id: model.id,
      uri: model.uri,
      title: model.title,
      artist: model.artist,
      album: model.albumArt,
      duration: model.duration,
      isLiked: model.isLiked,
    );
  }

  LocalSongModel toLocalSongModel() {
    return LocalSongModel(
      id: id,
      title: title,
      artist: artist,
      uri: uri,
      albumArt: album,
      duration: duration,
      isLiked: isLiked,
    );
  }
}
