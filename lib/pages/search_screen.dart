import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/pages/photo_viewer_screen.dart';
import 'package:musicapp/pages/video_player_screen.dart';
import 'package:musicapp/provider/home_provider.dart';
import 'package:musicapp/provider/search_provider.dart';
import 'package:musicapp/utils/gallery_route.dart';
import 'package:musicapp/widgets/bottom_sheet_lib.dart';
import 'package:musicapp/widgets/filter_button.dart';
import 'package:musicapp/widgets/song_tile.dart';
import 'package:musicapp/widgets/video_options_sheet.dart';
import 'package:musicapp/widgets/video_thumbnail.dart';

enum _SearchFilter { all, videos, photos, songs }

class SearchScreen extends ConsumerStatefulWidget {
  final bool initialShowVideos;
  final bool initialShowPhotos;

  const SearchScreen({
    super.key,
    this.initialShowVideos = true,
    this.initialShowPhotos = true,
  });

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  late _SearchFilter _filter;

  @override
  void initState() {
    super.initState();
    if (widget.initialShowVideos && !widget.initialShowPhotos) {
      _filter = _SearchFilter.videos;
    } else if (!widget.initialShowVideos && widget.initialShowPhotos) {
      _filter = _SearchFilter.photos;
    } else {
      _filter = _SearchFilter.all;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final homeState = ref.read(homeProvider);
      if (!homeState.isLoaded) {
        ref.read(homeProvider.notifier).fetchLocalVideos();
      }
      if (AudioController.instance.songs.value.isEmpty) {
        AudioController.instance.loadSongs(requestPermission: false);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyQuery(String query) {
    _searchController.text = query;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    ref.read(searchProvider.notifier).addToHistory(query);
    setState(() {});
  }

  void _openMedia(LocalVideoModel item, List<LocalVideoModel> list) {
    final q = _searchController.text.trim();
    if (q.isNotEmpty) {
      ref.read(searchProvider.notifier).addToHistory(q);
    }
    final cachedThumb = ref
        .read(homeProvider.notifier)
        .getCachedThumbnail(item.id);
    final rootNav = Navigator.of(context, rootNavigator: true);

    if (item.isPhoto) {
      final photosOnly = list.where((m) => m.isPhoto).toList();
      final idx = photosOnly.indexWhere((p) => p.id == item.id);
      rootNav.push(
        GalleryMediaRoute(
          page: PhotoViewerScreen(
            photo: item,
            photos: photosOnly,
            initialIndex: idx >= 0 ? idx : 0,
            initialThumbnailBytes: cachedThumb,
          ),
        ),
      );
    } else {
      final videosOnly = list.where((m) => m.isVideo).toList();
      final idx = videosOnly.indexWhere((v) => v.id == item.id);
      rootNav.push(
        GalleryMediaRoute(
          page: VideoPlayerScreen(
            video: item,
            playlist: videosOnly,
            initialIndex: idx >= 0 ? idx : 0,
            initialThumbnailBytes: cachedThumb,
          ),
        ),
      );
    }
  }

  String get _hintText {
    switch (_filter) {
      case _SearchFilter.videos:
        return 'Search local videos...';
      case _SearchFilter.photos:
        return 'Search local photos...';
      case _SearchFilter.songs:
        return 'Search local audio...';
      case _SearchFilter.all:
        return 'Search videos, photos & audio...';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final searchState = ref.watch(searchProvider);
    final homeState = ref.watch(homeProvider);
    final query = _searchController.text.trim();
    final isQueryEmpty = query.isEmpty;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        titleSpacing: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.iconTheme.color),
          onPressed: () => Navigator.pop(context),
        ),
        title: Padding(
          padding: EdgeInsets.only(right: 16.w),
          child: TextField(
            controller: _searchController,
            style: theme.textTheme.bodyLarge,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            onSubmitted: (val) {
              if (val.trim().isNotEmpty) {
                ref.read(searchProvider.notifier).addToHistory(val.trim());
              }
            },
            decoration: InputDecoration(
              hintText: _hintText,
              hintStyle: TextStyle(color: theme.hintColor, fontSize: 14.sp),
              border: InputBorder.none,
              filled: true,
              fillColor: theme.cardColor,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16.w,
                vertical: 10.h,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30.r),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30.r),
                borderSide: BorderSide.none,
              ),
              suffixIcon: !isQueryEmpty
                  ? IconButton(
                      icon: Icon(Icons.close, color: theme.iconTheme.color),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
          ),
        ),
      ),
      body: isQueryEmpty
          ? _buildHistoryAndFolders(
              context,
              searchState.history,
              homeState,
              theme,
            )
          : _buildSearchResults(context, query, homeState, theme, isDark),
    );
  }

  Widget _buildHistoryAndFolders(
    BuildContext context,
    List<String> history,
    HomeState homeState,
    ThemeData theme,
  ) {
    final folderNames = homeState.folders.map((f) => f.name).take(10).toList();

    return SingleChildScrollView(
      padding: EdgeInsets.all(16.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (history.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Searches',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(searchProvider.notifier).clearHistory(),
                  child: Text(
                    'Clear All',
                    style: TextStyle(
                      color: theme.primaryColor,
                      fontSize: 12.sp,
                    ),
                  ),
                ),
              ],
            ),
            ...history.map(
              (term) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history, color: Colors.grey),
                title: Text(term, style: theme.textTheme.bodyLarge),
                trailing: IconButton(
                  icon: Icon(Icons.close, size: 16.sp, color: Colors.grey),
                  onPressed: () =>
                      ref.read(searchProvider.notifier).removeFromHistory(term),
                ),
                onTap: () => _applyQuery(term),
              ),
            ),
            SizedBox(height: 20.h),
          ],

          if (folderNames.isNotEmpty) ...[
            Text(
              'Browse Device Folders',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              children: folderNames
                  .map(
                    (folder) => ActionChip(
                      label: Text(folder),
                      backgroundColor: theme.cardColor,
                      labelStyle: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18.r),
                      ),
                      onPressed: () => _applyQuery(folder),
                    ),
                  )
                  .toList(),
            ),
          ] else if (history.isEmpty) ...[
            SizedBox(height: 80.h),
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 52.sp,
                    color: theme.iconTheme.color?.withValues(alpha: 0.3),
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    'Search your local media',
                    style: theme.textTheme.titleMedium,
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    'Find videos & photos by title or folder, and songs by title or artist.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchResults(
    BuildContext context,
    String query,
    HomeState homeState,
    ThemeData theme,
    bool isDark,
  ) {
    final lowerQuery = query.toLowerCase();

    final matchedVideos = homeState.videos.where((v) {
      return v.title.toLowerCase().contains(lowerQuery) ||
          v.folderName.toLowerCase().contains(lowerQuery);
    }).toList();

    final matchedPhotos = homeState.photos.where((p) {
      return p.title.toLowerCase().contains(lowerQuery) ||
          p.folderName.toLowerCase().contains(lowerQuery);
    }).toList();

    return ValueListenableBuilder<List<LocalSongModel>>(
      valueListenable: AudioController.instance.songs,
      builder: (context, allSongs, _) {
        final matchedSongs = allSongs.where((s) {
          return s.title.toLowerCase().contains(lowerQuery) ||
              s.artist.toLowerCase().contains(lowerQuery) ||
              s.albumArt.toLowerCase().contains(lowerQuery);
        }).toList();

        final showVideos =
            _filter == _SearchFilter.all || _filter == _SearchFilter.videos;
        final showPhotos =
            _filter == _SearchFilter.all || _filter == _SearchFilter.photos;
        final showSongs =
            _filter == _SearchFilter.all || _filter == _SearchFilter.songs;

        final visibleVideos = showVideos ? matchedVideos : <LocalVideoModel>[];
        final visiblePhotos = showPhotos ? matchedPhotos : <LocalVideoModel>[];
        final visibleSongs = showSongs ? matchedSongs : <LocalSongModel>[];
        final isEmpty =
            visibleVideos.isEmpty &&
            visiblePhotos.isEmpty &&
            visibleSongs.isEmpty;

        final totalCount =
            matchedVideos.length + matchedPhotos.length + matchedSongs.length;

        return Column(
          children: [
            // Horizontal Filter Pills
            SizedBox(
              height: 48.h,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 4.h),
                children: [
                  FilterButton(
                    text: 'All ($totalCount)',
                    isActive: _filter == _SearchFilter.all,
                    onTap: () => setState(() => _filter = _SearchFilter.all),
                    isDarkTheme: isDark,
                  ),
                  SizedBox(width: 8.w),
                  FilterButton(
                    text: 'Videos (${matchedVideos.length})',
                    isActive: _filter == _SearchFilter.videos,
                    onTap: () => setState(() => _filter = _SearchFilter.videos),
                    isDarkTheme: isDark,
                  ),
                  SizedBox(width: 8.w),
                  FilterButton(
                    text: 'Photos (${matchedPhotos.length})',
                    isActive: _filter == _SearchFilter.photos,
                    onTap: () => setState(() => _filter = _SearchFilter.photos),
                    isDarkTheme: isDark,
                  ),
                  SizedBox(width: 8.w),
                  FilterButton(
                    text: 'Songs (${matchedSongs.length})',
                    isActive: _filter == _SearchFilter.songs,
                    onTap: () => setState(() => _filter = _SearchFilter.songs),
                    isDarkTheme: isDark,
                  ),
                ],
              ),
            ),

            Expanded(
              child: isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 28.w),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 52.sp,
                              color: theme.iconTheme.color?.withValues(
                                alpha: 0.35,
                              ),
                            ),
                            SizedBox(height: 12.h),
                            Text(
                              'No local media found for "$query"',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium,
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              'Try a different keyword or filter.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 8.h,
                      ),
                      children: [
                        if (visibleVideos.isNotEmpty) ...[
                          Padding(
                            padding: EdgeInsets.only(bottom: 10.h, top: 4.h),
                            child: Text(
                              'Videos',
                              style: TextStyle(
                                color: theme.textTheme.headlineMedium?.color,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          ...visibleVideos.map(
                            (video) => _buildMediaTile(
                              video,
                              visibleVideos,
                              theme,
                            ),
                          ),
                          SizedBox(height: 12.h),
                        ],
                        if (visiblePhotos.isNotEmpty) ...[
                          Padding(
                            padding: EdgeInsets.only(bottom: 10.h, top: 4.h),
                            child: Text(
                              'Photos',
                              style: TextStyle(
                                color: theme.textTheme.headlineMedium?.color,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          ...visiblePhotos.map(
                            (photo) => _buildMediaTile(
                              photo,
                              visiblePhotos,
                              theme,
                            ),
                          ),
                          SizedBox(height: 12.h),
                        ],
                        if (visibleSongs.isNotEmpty) ...[
                          Padding(
                            padding: EdgeInsets.only(bottom: 10.h, top: 4.h),
                            child: Text(
                              'Songs',
                              style: TextStyle(
                                color: theme.textTheme.headlineMedium?.color,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          ...visibleSongs.map((song) {
                            final isPlaying =
                                song.id ==
                                AudioController.instance.currentsong?.id;
                            return SongTile(
                              key: ValueKey('search_song_${song.id}'),
                              title: song.title,
                              artist: song.artist,
                              duration: song.duration,
                              songId: song.id,
                              imageUrl: song.artworkUrl,
                              isDarkTheme: isDark,
                              isPlaying: isPlaying,
                              onTap: () {
                                ref
                                    .read(searchProvider.notifier)
                                    .addToHistory(query);
                                final originalIndex = allSongs.indexOf(song);
                                if (originalIndex != -1) {
                                  AudioController.instance.playSong(
                                    originalIndex,
                                  );
                                }
                                FocusScope.of(context).unfocus();
                              },
                              onMenuTap: () {
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (_) => SongOptionsWidget(
                                    songId: song.id,
                                    title: song.title,
                                    artist: song.artist,
                                    filePath: song.uri,
                                    imageUrl: song.artworkUrl,
                                  ),
                                );
                              },
                            );
                          }),
                        ],
                        SizedBox(height: 40.h),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMediaTile(
    LocalVideoModel item,
    List<LocalVideoModel> list,
    ThemeData theme,
  ) {
    final subtitle = item.isPhoto
        ? '${item.folderName} • Photo'
        : '${item.folderName} • ${item.formattedDuration}';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openMedia(item, list),
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        child: Row(
          children: [
            VideoThumbnailWidget(
              video: item,
              width: item.isPhoto ? 56.w : 82.w,
              height: 50.h,
              borderRadius: 6.r,
              showDurationBadge: item.isVideo,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.textTheme.bodyLarge?.color,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.sp,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.textTheme.bodyMedium?.color,
                      fontSize: 12.sp,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.more_vert,
                color: theme.iconTheme.color?.withValues(alpha: 0.6),
                size: 20.sp,
              ),
              onPressed: () {
                VideoOptionsSheet.show(
                  context,
                  video: item,
                  onPlay: () => _openMedia(item, list),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
