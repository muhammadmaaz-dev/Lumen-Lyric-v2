import 'dart:io';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/services/song_cache_service.dart';
import 'package:musicapp/services/storage_permission_service.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioController {
  static final AudioController instance = AudioController._instance();
  factory AudioController() => instance;
  AudioController._instance() {
    _setupAudioPlayer();
  }

  final AudioPlayer audioPlayer = AudioPlayer();
  final OnAudioQuery audioQuery = OnAudioQuery();
  final SongCacheService _cacheService = SongCacheService.instance;
  final StoragePermissionService _permissionService =
      StoragePermissionService.instance;

  final ValueNotifier<List<LocalSongModel>> songs =
      ValueNotifier<List<LocalSongModel>>([]);

  final ValueNotifier<bool> isLoadingSongs = ValueNotifier<bool>(false);
  final ValueNotifier<MediaPermissionState> audioPermissionState =
      ValueNotifier<MediaPermissionState>(MediaPermissionState.denied);

  final ValueNotifier<List<LocalSongModel>> playbackQueue =
      ValueNotifier<List<LocalSongModel>>([]);
  final ValueNotifier<int> queueIndex = ValueNotifier<int>(-1);
  bool _isPlayingFromQueue = false;

  final ValueNotifier<int> currentIndex = ValueNotifier<int>(-1);
  final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);
  final ValueNotifier<String?> currentLrcContent = ValueNotifier<String?>(null);
  final ValueNotifier<String> currentLyrics = ValueNotifier<String>(
    'No Lyrics Available',
  );

  bool _isFetching = false;
  bool _isPlayerDismissed = false;

  LocalSongModel? get currentsong {
    if (_isPlayingFromQueue &&
        queueIndex.value != -1 &&
        queueIndex.value < playbackQueue.value.length) {
      return playbackQueue.value[queueIndex.value];
    }
    return currentIndex.value != -1 && currentIndex.value < songs.value.length
        ? songs.value[currentIndex.value]
        : null;
  }

  void _setupAudioPlayer() {
    audioPlayer.playerStateStream.listen((playerState) {
      isPlaying.value = playerState.playing;

      if (playerState.processingState == ProcessingState.completed) {
        isPlaying.value = false;
      }
    });

    audioPlayer.currentIndexStream.listen((index) {
      if (index != null && !_isPlayerDismissed) {
        currentIndex.value = index;

        if (_isPlayingFromQueue) {
          queueIndex.value = index;
        }

        final song = currentsong;
        if (song != null) {
          _fetchLyrics(song.uri);
        }
      }
    });
  }

  Future<bool> loadSongsFromCache() async {
    try {
      isLoadingSongs.value = true;
      final cachedSongs = await _cacheService.loadFromCache();
      if (cachedSongs != null && cachedSongs.isNotEmpty) {
        songs.value = cachedSongs;
        await _restoreLikes();
        isLoadingSongs.value = false;
        return true;
      }
      isLoadingSongs.value = false;
      return false;
    } catch (_) {
      isLoadingSongs.value = false;
      return false;
    }
  }

  Future<void> loadSongsInBackground() async {
    if (_isFetching) return;
    final currentPerm = await _permissionService.checkAudioPermission();
    audioPermissionState.value = currentPerm;
    if (currentPerm != MediaPermissionState.granted) {
      return;
    }
    await loadSongsFull(requestIfNeeded: false);
  }

  Future<void> loadSongs({bool requestPermission = true}) async {
    await loadSongsFull(requestIfNeeded: requestPermission);
  }

  Future<void> loadSongsFull({bool requestIfNeeded = true}) async {
    if (_isFetching) return;
    _isFetching = true;
    isLoadingSongs.value = true;

    try {
      final permState = requestIfNeeded
          ? await _permissionService.requestAudioPermission()
          : await _permissionService.checkAudioPermission();

      audioPermissionState.value = permState;

      if (permState != MediaPermissionState.granted) {
        _isFetching = false;
        isLoadingSongs.value = false;
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final hiddenIds = prefs.getStringList('hidden_song_ids') ?? [];

      final List<LocalSongModel> loadedSongs = [];
      final Set<String> seenPaths = {};

      try {
        final systemSongs = await audioQuery.querySongs(
          sortType: SongSortType.DATE_ADDED,
          orderType: OrderType.DESC_OR_GREATER,
          uriType: UriType.EXTERNAL,
          ignoreCase: true,
        );

        for (final s in systemSongs) {
          if (hiddenIds.contains(s.id.toString())) continue;
          if (s.data.isEmpty || seenPaths.contains(s.data)) continue;
          if ((s.duration ?? 0) <= 0) continue;

          final customTitle = prefs.getString('custom_title_${s.id}');
          final rawArtist = s.artist;
          final artist = (rawArtist == null ||
                  rawArtist.isEmpty ||
                  rawArtist == '<unknown>')
              ? 'Unknown Artist'
              : rawArtist;

          loadedSongs.add(
            LocalSongModel(
              id: s.id,
              title: (customTitle != null && customTitle.isNotEmpty)
                  ? customTitle
                  : s.title,
              artist: artist,
              uri: s.data,
              duration: s.duration ?? 0,
              albumArt: s.album ?? '',
              isLiked: false,
            ),
          );
          seenPaths.add(s.data);
        }
      } catch (_) {
        // Keep existing or empty list on query failure
      }

      songs.value = loadedSongs;
      await _restoreLikes();

      if (loadedSongs.isNotEmpty) {
        await _cacheService.saveToCache(songs.value);
      } else {
        await _cacheService.clearCache();
      }
    } finally {
      _isFetching = false;
      isLoadingSongs.value = false;
    }
  }

  Uri _buildUri(String uri) {
    if (uri.startsWith('content://')) return Uri.parse(uri);
    if (uri.startsWith('/') || uri.startsWith('file://')) {
      return uri.startsWith('file://') ? Uri.parse(uri) : Uri.file(uri);
    }
    return Uri.file(uri);
  }

  AudioSource _createAudioSource(LocalSongModel song) {
    final audioUri = _buildUri(song.uri);

    return AudioSource.uri(
      audioUri,
      tag: MediaItem(
        id: song.id.toString(),
        album: song.albumArt.isNotEmpty ? song.albumArt : 'Local Audio',
        title: song.title,
        artist: song.artist,
      ),
    );
  }

  Future<void> toggleLike(int songId) async {
    final currentList = songs.value;
    final index = currentList.indexWhere((s) => s.id == songId);

    if (index != -1) {
      final newList = List<LocalSongModel>.from(currentList);
      final newStatus = !newList[index].isLiked;

      newList[index] = newList[index].copyWith(isLiked: newStatus);
      songs.value = newList;

      await _saveLikesToPrefs();
    }
  }

  Future<void> _saveLikesToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final likedPaths = songs.value
        .where((s) => s.isLiked)
        .map((s) => s.uri)
        .toList();
    await prefs.setStringList('liked_song_paths', likedPaths);
  }

  Future<void> _restoreLikes() async {
    final prefs = await SharedPreferences.getInstance();
    final likedPaths = prefs.getStringList('liked_song_paths') ?? [];
    final legacyIds = prefs.getStringList('liked_songs') ?? [];

    if (songs.value.isNotEmpty) {
      final newList = List<LocalSongModel>.from(songs.value);
      bool changed = false;

      for (int i = 0; i < newList.length; i++) {
        final song = newList[i];
        if (likedPaths.contains(song.uri) ||
            legacyIds.contains(song.id.toString())) {
          newList[i] = song.copyWith(isLiked: true);
          changed = true;
        }
      }

      if (changed) {
        songs.value = newList;
      }
    }
  }

  Future<void> playSong(int index) async {
    _isPlayerDismissed = false;
    if (index < 0 || index >= songs.value.length) return;

    _isPlayingFromQueue = false;
    playbackQueue.value = [];
    queueIndex.value = -1;
    currentIndex.value = index;

    try {
      await audioPlayer.setAudioSources(
        songs.value.map(_createAudioSource).toList(),
        initialIndex: index,
      );
      await audioPlayer.play();
    } catch (_) {
      // Playback error
    }
  }

  Future<void> playFromPlaylist(
    List<LocalSongModel> playlistSongs,
    int index,
  ) async {
    _isPlayerDismissed = false;
    if (index < 0 || index >= playlistSongs.length) return;

    _isPlayingFromQueue = true;
    playbackQueue.value = playlistSongs;
    queueIndex.value = index;
    currentIndex.value = index;

    try {
      await audioPlayer.setAudioSources(
        playlistSongs.map(_createAudioSource).toList(),
        initialIndex: index,
      );
      await audioPlayer.play();
    } catch (_) {
      // Playback error
    }
  }

  Future<void> shuffleAllSongs() async {
    if (songs.value.isEmpty) return;
    final shuffled = List<LocalSongModel>.from(songs.value)..shuffle();
    await playFromPlaylist(shuffled, 0);
  }

  Future<void> closePlayer() async {
    _isPlayerDismissed = true;
    await audioPlayer.stop();

    currentIndex.value = -1;
    queueIndex.value = -1;
    isPlaying.value = false;
    currentLyrics.value = 'No Lyrics Available';
    currentLrcContent.value = null;
  }

  Future<void> pauseSong() async {
    await audioPlayer.pause();
    isPlaying.value = false;
  }

  Future<void> resumeSong() async {
    await audioPlayer.play();
    isPlaying.value = true;
  }

  void tooglePlayPause() async {
    if (isPlaying.value) {
      await pauseSong();
    } else {
      await resumeSong();
    }
  }

  Future<void> nextSong() async {
    if (audioPlayer.hasNext) {
      await audioPlayer.seekToNext();
    } else {
      await audioPlayer.stop();
    }
  }

  Future<void> previousSong() async {
    if (audioPlayer.hasPrevious) {
      await audioPlayer.seekToPrevious();
    } else {
      await audioPlayer.seek(Duration.zero);
    }
  }

  void clearQueue() {
    _isPlayingFromQueue = false;
    playbackQueue.value = [];
    queueIndex.value = -1;
  }

  Future<void> _fetchLyrics(String filePath) async {
    currentLyrics.value = 'Loading...';
    currentLrcContent.value = null;

    if (filePath.startsWith('content://')) {
      currentLyrics.value = 'No Lyrics Available';
      return;
    }

    try {
      final lrcFile = File(
        filePath.replaceAll(
          RegExp(r'\.(mp3|m4a|flac|wav|ogg|aac)$', caseSensitive: false),
          '.lrc',
        ),
      );

      if (await lrcFile.exists()) {
        final content = await lrcFile.readAsString();
        currentLrcContent.value = content;
        currentLyrics.value = 'Synced Lyrics Available';
        return;
      }

      final txtFile = File(
        filePath.replaceAll(
          RegExp(r'\.(mp3|m4a|flac|wav|ogg|aac)$', caseSensitive: false),
          '.txt',
        ),
      );

      if (await txtFile.exists()) {
        final content = await txtFile.readAsString();
        if (content.trim().isNotEmpty) {
          currentLyrics.value = content;
          return;
        }
      }

      currentLyrics.value = 'No Lyrics Available';
    } catch (_) {
      currentLyrics.value = 'No Lyrics Available';
    }
  }

  Future<void> hideSongFromLibrary(int songId) async {
    final prefs = await SharedPreferences.getInstance();
    final hiddenIds = prefs.getStringList('hidden_song_ids') ?? [];

    if (!hiddenIds.contains(songId.toString())) {
      hiddenIds.add(songId.toString());
      await prefs.setStringList('hidden_song_ids', hiddenIds);
    }

    songs.value = songs.value.where((song) => song.id != songId).toList();

    if (currentsong?.id == songId) {
      await closePlayer();
    }
    await _saveLikesToPrefs();
    await _cacheService.saveToCache(songs.value);
  }

  Future<void> renameSong(int songId, String newTitle) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('custom_title_$songId', newTitle);
    final index = songs.value.indexWhere((s) => s.id == songId);
    if (index != -1) {
      final updatedList = List<LocalSongModel>.from(songs.value);
      updatedList[index] = updatedList[index].copyWith(title: newTitle);
      songs.value = updatedList;
      await _cacheService.saveToCache(updatedList);
    }
  }
}
