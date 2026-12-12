import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:miniplayer/miniplayer.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/models/playlist_model.dart';
import 'package:musicapp/pages/full_player.dart';
import 'package:musicapp/pages/photo_viewer_screen.dart';
import 'package:musicapp/pages/video_player_screen.dart';
import 'package:musicapp/pages/SettingScreen/song_picker_screen.dart';
import 'package:musicapp/provider/home_provider.dart';
import 'package:musicapp/provider/playlist_provider.dart';
import 'package:musicapp/utils/gallery_route.dart';
import 'package:musicapp/widgets/playlist_dialog.dart';
import 'package:musicapp/widgets/song_tile.dart';
import 'package:musicapp/widgets/video_thumbnail.dart';
import 'package:on_audio_query/on_audio_query.dart' hide PlaylistModel;

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  final String playlistId;

  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  double get _playerMinHeight => 62.h;
  final controller = AudioController.instance;
  final MiniplayerController _miniplayerController = MiniplayerController();

  Future<void> _editPlaylistName(PlaylistModel playlist) async {
    final newName = await PlaylistDialog.show(
      context: context,
      initialName: playlist.name,
      isEditing: true,
    );
    if (newName != null && newName.isNotEmpty && newName != playlist.name) {
      await ref
          .read(playlistProvider.notifier)
          .updatePlaylistName(widget.playlistId, newName);
    }
  }

  Future<void> _deletePlaylist(PlaylistModel playlist) async {
    final confirmed = await DeletePlaylistDialog.show(
      context: context,
      playlistName: playlist.name,
    );
    if (confirmed) {
      await ref
          .read(playlistProvider.notifier)
          .deletePlaylist(widget.playlistId);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _addMedia() async {
    final result = await SongPickerScreen.show(context, widget.playlistId);

    if (result != null && result.isNotEmpty) {
      final notifier = ref.read(playlistProvider.notifier);
      if (result.songIds.isNotEmpty) {
        await notifier.addSongsToPlaylist(widget.playlistId, result.songIds);
      }
      if (result.videoIds.isNotEmpty) {
        await notifier.addVideosToPlaylist(widget.playlistId, result.videoIds);
      }
    }
  }

  Future<void> _removeSong(int songId) async {
    await ref
        .read(playlistProvider.notifier)
        .removeSongFromPlaylist(widget.playlistId, songId);
  }

  Future<void> _removeVideo(String videoId) async {
    await ref
        .read(playlistProvider.notifier)
        .removeVideoFromPlaylist(widget.playlistId, videoId);
  }

  List<LocalSongModel> _getPlaylistSongs(PlaylistModel playlist) {
    final allSongs = controller.songs.value;
    final byId = {for (final s in allSongs) s.id: s};
    return playlist.songIds
        .map((id) => byId[id])
        .whereType<LocalSongModel>()
        .toList();
  }

  List<LocalVideoModel> _getPlaylistMedia(
    PlaylistModel playlist,
    HomeState homeState,
  ) {
    final byId = {for (final m in homeState.allMedia) m.id: m};
    return playlist.videoIds
        .map((id) => byId[id])
        .whereType<LocalVideoModel>()
        .toList();
  }

  void _playSong(LocalSongModel song, List<LocalSongModel> playlistSongs) {
    final index = playlistSongs.indexWhere((s) => s.id == song.id);
    if (index != -1) {
      controller.playFromPlaylist(playlistSongs, index);
    }
  }

  void _openMediaItem(LocalVideoModel item, List<LocalVideoModel> allItems) {
    final cachedThumb = ref
        .read(homeProvider.notifier)
        .getCachedThumbnail(item.id);
    final rootNav = Navigator.of(context, rootNavigator: true);

    if (item.isPhoto) {
      final photosOnly = allItems.where((m) => m.isPhoto).toList();
      final index = photosOnly.indexWhere((p) => p.id == item.id);
      rootNav.push(
        GalleryMediaRoute(
          page: PhotoViewerScreen(
            photo: item,
            photos: photosOnly,
            initialIndex: index >= 0 ? index : 0,
            initialThumbnailBytes: cachedThumb,
          ),
        ),
      );
    } else {
      final videosOnly = allItems.where((m) => m.isVideo).toList();
      final index = videosOnly.indexWhere((v) => v.id == item.id);
      rootNav.push(
        GalleryMediaRoute(
          page: VideoPlayerScreen(
            video: item,
            playlist: videosOnly,
            initialIndex: index >= 0 ? index : 0,
            initialThumbnailBytes: cachedThumb,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final playlist = ref.watch(playlistByIdProvider(widget.playlistId));
    final homeState = ref.watch(homeProvider);
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    if (playlist == null) {
      return Scaffold(
        body: Center(
          child: Text(
            'Playlist not found',
            style: TextStyle(color: isDarkTheme ? Colors.white : Colors.black),
          ),
        ),
      );
    }

    final backgroundColor = isDarkTheme
        ? const Color(0xff000000)
        : const Color(0xfff3f4f6);
    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final cardColor = isDarkTheme
        ? const Color(0xff1a1a1a)
        : const Color(0xfff0f0f0);
    final iconColor = isDarkTheme ? Colors.white70 : Colors.black54;

    final playlistSongs = _getPlaylistSongs(playlist);
    final playlistMedia = _getPlaylistMedia(playlist, homeState);
    final isEmpty = playlistSongs.isEmpty && playlistMedia.isEmpty;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    SizedBox(height: 44.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.arrow_back,
                            color: textColor,
                            size: 26.sp,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Text(
                          'Playlist',
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 22.sp,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.search, color: textColor),
                          onPressed: () {
                            showSearch(
                              context: context,
                              delegate: _PlaylistMediaSearchDelegate(
                                playlistSongs: playlistSongs,
                                playlistVideos: playlistMedia,
                                isDarkTheme: isDarkTheme,
                                onSongTap: (song) =>
                                    _playSong(song, playlistSongs),
                                onVideoTap: (item) =>
                                    _openMediaItem(item, playlistMedia),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 18.h),
                    Padding(
                      padding: EdgeInsets.all(16.r),
                      child: Row(
                        children: [
                          Container(
                            width: 90.w,
                            height: 90.h,
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.queue_music_rounded,
                                size: 36.sp,
                                color: iconColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  playlist.name,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 20.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  playlist.itemCountLabel,
                                  style: TextStyle(
                                    color: iconColor,
                                    fontSize: 12.sp,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _buildActionButton(
                                      icon: Icons.delete_outline,
                                      onTap: () => _deletePlaylist(playlist),
                                      isDarkTheme: isDarkTheme,
                                    ),
                                    const SizedBox(width: 12),
                                    _buildActionButton(
                                      icon: Icons.edit_outlined,
                                      onTap: () => _editPlaylistName(playlist),
                                      isDarkTheme: isDarkTheme,
                                    ),
                                    const SizedBox(width: 12),
                                    _buildActionButton(
                                      icon: Icons.add,
                                      onTap: _addMedia,
                                      isDarkTheme: isDarkTheme,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (isEmpty)
                SliverToBoxAdapter(
                  child: Container(
                    height: 220,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.queue_music_rounded,
                          size: 48,
                          color: iconColor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No media in this playlist',
                          style: TextStyle(color: iconColor, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _addMedia,
                          icon: Icon(Icons.add, color: textColor),
                          label: Text(
                            'Add Media',
                            style: TextStyle(color: textColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                if (playlistMedia.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 10.h),
                      child: Text(
                        'Videos & Photos (${playlistMedia.length})',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final item = playlistMedia[index];
                        final subtitle = item.isPhoto
                            ? '${item.folderName} • Photo'
                            : '${item.folderName} • ${item.formattedDuration}';
                        return Padding(
                          padding: EdgeInsets.only(bottom: 12.h),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _openMediaItem(item, playlistMedia),
                            child: Row(
                              children: [
                                VideoThumbnailWidget(
                                  video: item,
                                  width: item.isPhoto ? 56.w : 78.w,
                                  height: 48.h,
                                  borderRadius: 8.r,
                                  showDurationBadge: item.isVideo,
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: textColor,
                                          fontSize: 14.sp,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(height: 3.h),
                                      Text(
                                        subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: iconColor,
                                          fontSize: 11.sp,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  icon: Icon(Icons.more_vert, color: textColor),
                                  color: isDarkTheme
                                      ? Colors.grey[900]
                                      : Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  onSelected: (val) {
                                    if (val == 'remove') {
                                      _removeVideo(item.id);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem<String>(
                                      value: 'remove',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.remove_circle_outline,
                                            size: 20,
                                            color: Colors.red[400],
                                          ),
                                          const SizedBox(width: 12),
                                          const Text('Remove from playlist'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }, childCount: playlistMedia.length),
                    ),
                  ),
                ],

                if (playlistSongs.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 10.h),
                      child: Text(
                        'Songs (${playlistSongs.length})',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final song = playlistSongs[index];
                        return ValueListenableBuilder<int>(
                          valueListenable: controller.currentIndex,
                          builder: (context, currentIndex, _) {
                            final isPlaying =
                                song.id == controller.currentsong?.id;

                            return SongTile(
                              title: song.title,
                              artist: song.artist,
                              duration: song.duration,
                              songId: song.id,
                              isDarkTheme: isDarkTheme,
                              isPlaying: isPlaying,
                              imageUrl: song.artworkUrl,
                              onTap: () => _playSong(song, playlistSongs),
                              menuItems: [
                                PopupMenuItem<String>(
                                  value: 'remove',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.remove_circle_outline,
                                        size: 20,
                                        color: Colors.red[400],
                                      ),
                                      const SizedBox(width: 12),
                                      const Text('Remove from playlist'),
                                    ],
                                  ),
                                ),
                              ],
                              onMenuItemSelected: (value) {
                                if (value == 'remove') {
                                  _removeSong(song.id);
                                }
                              },
                            );
                          },
                        );
                      }, childCount: playlistSongs.length),
                    ),
                  ),
                ],
              ],

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),

          // Mini Player
          ValueListenableBuilder<int>(
            valueListenable: controller.currentIndex,
            builder: (context, currentIndex, child) {
              if (currentIndex == -1) {
                return const SizedBox.shrink();
              }

              return Miniplayer(
                controller: _miniplayerController,
                minHeight: _playerMinHeight,
                maxHeight: MediaQuery.of(context).size.height,
                elevation: 8,
                curve: Curves.easeOutQuart,
                onDismiss: () {
                  controller.closePlayer();
                },
                builder: (height, percentage) {
                  final song = controller.currentsong;
                  if (song == null) return const SizedBox.shrink();

                  if (percentage > 0.2) {
                    return FullPlayer(
                      miniplayerController: _miniplayerController,
                    );
                  }

                  return _buildMiniPlayerContent(
                    song: song,
                    isDarkTheme: isDarkTheme,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMiniPlayerContent({
    required LocalSongModel song,
    required bool isDarkTheme,
  }) {
    final miniPlayerBgColor = isDarkTheme
        ? Colors.grey.shade900
        : Colors.grey.shade100;
    final miniPlayerTextColor = isDarkTheme ? Colors.white : Colors.black;
    final miniPlayerSubTextColor = isDarkTheme
        ? Colors.white70
        : Colors.black54;
    final miniPlayerIconColor = isDarkTheme ? Colors.white : Colors.black;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _miniplayerController.animateToHeight(state: PanelState.MAX);
      },
      child: Container(
        height: _playerMinHeight,
        decoration: BoxDecoration(
          color: miniPlayerBgColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: QueryArtworkWidget(
                          id: song.id,
                          type: ArtworkType.AUDIO,
                          artworkHeight: 44,
                          artworkWidth: 44,
                          artworkFit: BoxFit.cover,
                          nullArtworkWidget: Icon(
                            Icons.music_note,
                            color: miniPlayerTextColor,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: miniPlayerTextColor,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: miniPlayerSubTextColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.skip_previous,
                        color: miniPlayerIconColor,
                      ),
                      onPressed: controller.previousSong,
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: controller.isPlaying,
                      builder: (context, isPlaying, _) {
                        return IconButton(
                          icon: Icon(
                            isPlaying ? Icons.pause : Icons.play_arrow,
                            color: miniPlayerIconColor,
                          ),
                          onPressed: controller.tooglePlayPause,
                        );
                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.skip_next, color: miniPlayerIconColor),
                      onPressed: controller.nextSong,
                    ),
                  ],
                ),
              ),
            ),
            StreamBuilder<Duration>(
              stream: controller.audioPlayer.positionStream,
              builder: (context, positionSnapshot) {
                return StreamBuilder<Duration?>(
                  stream: controller.audioPlayer.durationStream,
                  builder: (context, durationSnapshot) {
                    final position = positionSnapshot.data ?? Duration.zero;
                    final duration =
                        durationSnapshot.data ?? const Duration(seconds: 1);
                    final progress = duration.inMilliseconds > 0
                        ? position.inMilliseconds / duration.inMilliseconds
                        : 0.0;

                    return LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 2,
                      backgroundColor: isDarkTheme
                          ? Colors.grey[800]
                          : Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDarkTheme ? Colors.white : Colors.black,
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    required bool isDarkTheme,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isDarkTheme ? Colors.grey[800] : Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isDarkTheme ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}

class _PlaylistMediaSearchDelegate extends SearchDelegate<void> {
  final List<LocalSongModel> playlistSongs;
  final List<LocalVideoModel> playlistVideos;
  final bool isDarkTheme;
  final void Function(LocalSongModel) onSongTap;
  final void Function(LocalVideoModel) onVideoTap;

  _PlaylistMediaSearchDelegate({
    required this.playlistSongs,
    required this.playlistVideos,
    required this.isDarkTheme,
    required this.onSongTap,
    required this.onVideoTap,
  });

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: isDarkTheme ? Colors.black : Colors.white,
        iconTheme: IconThemeData(
          color: isDarkTheme ? Colors.white : Colors.black,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(
          color: isDarkTheme ? Colors.grey : Colors.grey[600],
        ),
      ),
      textTheme: TextTheme(
        titleLarge: TextStyle(color: isDarkTheme ? Colors.white : Colors.black),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () => query = '',
      ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildSearchResults(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildSearchResults(context);

  Widget _buildSearchResults(BuildContext context) {
    final lower = query.toLowerCase();
    final matchedVideos = playlistVideos.where((v) {
      return v.title.toLowerCase().contains(lower) ||
          v.folderName.toLowerCase().contains(lower);
    }).toList();
    final matchedSongs = playlistSongs.where((s) {
      return s.title.toLowerCase().contains(lower) ||
          s.artist.toLowerCase().contains(lower);
    }).toList();

    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final secondaryTextColor = isDarkTheme ? Colors.grey[400] : Colors.grey;

    if (matchedVideos.isEmpty && matchedSongs.isEmpty) {
      return Container(
        color: isDarkTheme ? Colors.black : Colors.white,
        alignment: Alignment.center,
        child: Text(
          'No matching media in playlist',
          style: TextStyle(color: secondaryTextColor),
        ),
      );
    }

    return Container(
      color: isDarkTheme ? Colors.black : Colors.white,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...matchedVideos.map(
            (video) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: VideoThumbnailWidget(
                video: video,
                width: 64,
                height: 40,
                borderRadius: 6,
                showDurationBadge: false,
              ),
              title: Text(video.title, style: TextStyle(color: textColor)),
              subtitle: Text(
                '${video.folderName} • ${video.formattedDuration}',
                style: TextStyle(color: secondaryTextColor),
              ),
              onTap: () {
                close(context, null);
                onVideoTap(video);
              },
            ),
          ),
          ...matchedSongs.map(
            (song) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isDarkTheme
                      ? const Color(0xff2a2a2a)
                      : const Color(0xfff0f0f0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: QueryArtworkWidget(
                    id: song.id,
                    type: ArtworkType.AUDIO,
                    nullArtworkWidget: Icon(
                      Icons.music_note,
                      color: secondaryTextColor,
                    ),
                  ),
                ),
              ),
              title: Text(song.title, style: TextStyle(color: textColor)),
              subtitle: Text(
                song.artist,
                style: TextStyle(color: secondaryTextColor),
              ),
              onTap: () {
                close(context, null);
                onSongTap(song);
              },
            ),
          ),
        ],
      ),
    );
  }
}
