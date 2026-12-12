import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:musicapp/models/playlist_model.dart';

class PlaylistNotifier extends StateNotifier<List<PlaylistModel>> {
  static const String _storageKey = 'playlists_data';

  PlaylistNotifier() : super([]) {
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);

      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        state = jsonList
            .map((json) => PlaylistModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      state = [];
    }
  }

  Future<void> _savePlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = state.map((playlist) => playlist.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(jsonList));
    } catch (_) {
      // Handle save error silently
    }
  }

  Future<PlaylistModel> createPlaylist(String name) async {
    final newPlaylist = PlaylistModel.create(name: name);
    state = [...state, newPlaylist];
    await _savePlaylists();
    return newPlaylist;
  }

  Future<void> updatePlaylistName(String playlistId, String newName) async {
    state = state.map((playlist) {
      if (playlist.id == playlistId) {
        return playlist.copyWith(name: newName);
      }
      return playlist;
    }).toList();
    await _savePlaylists();
  }

  Future<void> deletePlaylist(String playlistId) async {
    state = state.where((playlist) => playlist.id != playlistId).toList();
    await _savePlaylists();
  }

  Future<void> addSongToPlaylist(String playlistId, int songId) async {
    state = state.map((playlist) {
      if (playlist.id == playlistId) {
        if (!playlist.songIds.contains(songId)) {
          return playlist.copyWith(songIds: [...playlist.songIds, songId]);
        }
      }
      return playlist;
    }).toList();
    await _savePlaylists();
  }

  Future<void> addSongsToPlaylist(String playlistId, List<int> songIds) async {
    state = state.map((playlist) {
      if (playlist.id == playlistId) {
        final existingSongIds = Set<int>.from(playlist.songIds);
        final newSongIds = songIds.where((id) => !existingSongIds.contains(id));
        return playlist.copyWith(songIds: [...playlist.songIds, ...newSongIds]);
      }
      return playlist;
    }).toList();
    await _savePlaylists();
  }

  Future<void> removeSongFromPlaylist(String playlistId, int songId) async {
    state = state.map((playlist) {
      if (playlist.id == playlistId) {
        return playlist.copyWith(
          songIds: playlist.songIds.where((id) => id != songId).toList(),
        );
      }
      return playlist;
    }).toList();
    await _savePlaylists();
  }

  Future<void> addVideoToPlaylist(String playlistId, String videoId) async {
    state = state.map((playlist) {
      if (playlist.id == playlistId) {
        if (!playlist.videoIds.contains(videoId)) {
          return playlist.copyWith(videoIds: [...playlist.videoIds, videoId]);
        }
      }
      return playlist;
    }).toList();
    await _savePlaylists();
  }

  Future<void> addVideosToPlaylist(
    String playlistId,
    List<String> videoIds,
  ) async {
    state = state.map((playlist) {
      if (playlist.id == playlistId) {
        final existing = Set<String>.from(playlist.videoIds);
        final additions = videoIds.where((id) => !existing.contains(id));
        return playlist.copyWith(
          videoIds: [...playlist.videoIds, ...additions],
        );
      }
      return playlist;
    }).toList();
    await _savePlaylists();
  }

  Future<void> removeVideoFromPlaylist(
    String playlistId,
    String videoId,
  ) async {
    state = state.map((playlist) {
      if (playlist.id == playlistId) {
        return playlist.copyWith(
          videoIds: playlist.videoIds.where((id) => id != videoId).toList(),
        );
      }
      return playlist;
    }).toList();
    await _savePlaylists();
  }

  PlaylistModel? getPlaylistById(String playlistId) {
    try {
      return state.firstWhere((playlist) => playlist.id == playlistId);
    } catch (_) {
      return null;
    }
  }
}

final playlistProvider =
    StateNotifierProvider<PlaylistNotifier, List<PlaylistModel>>((ref) {
      return PlaylistNotifier();
    });

final playlistByIdProvider = Provider.family<PlaylistModel?, String>((ref, id) {
  final playlists = ref.watch(playlistProvider);
  final matches = playlists.where((playlist) => playlist.id == id);
  return matches.isEmpty ? null : matches.first;
});
