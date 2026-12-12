import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/provider/home_provider.dart';
import 'package:musicapp/provider/playlist_provider.dart';
import 'package:musicapp/widgets/filter_button.dart';
import 'package:musicapp/widgets/video_thumbnail.dart';
import 'package:on_audio_query/on_audio_query.dart';

enum _PickerTab { songs, videos, photos }

class MediaPickerResult {
  final List<int> songIds;
  final List<String> videoIds;

  const MediaPickerResult({
    this.songIds = const [],
    this.videoIds = const [],
  });

  bool get isNotEmpty => songIds.isNotEmpty || videoIds.isNotEmpty;
}

class SongPickerScreen extends ConsumerStatefulWidget {
  final String playlistId;

  const SongPickerScreen({super.key, required this.playlistId});

  static Future<MediaPickerResult?> show(
    BuildContext context,
    String playlistId,
  ) {
    return showCupertinoModalBottomSheet<MediaPickerResult>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => SongPickerScreen(playlistId: playlistId),
    );
  }

  @override
  ConsumerState<SongPickerScreen> createState() => _SongPickerScreenState();
}

class _SongPickerScreenState extends ConsumerState<SongPickerScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<int> _selectedSongIds = {};
  final Set<String> _selectedMediaIds = {};
  String _searchQuery = '';
  _PickerTab _activeTab = _PickerTab.songs;

  int get _totalSelected => _selectedSongIds.length + _selectedMediaIds.length;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LocalSongModel> _getFilteredSongs() {
    final allSongs = AudioController.instance.songs.value;
    final playlist = ref.read(playlistByIdProvider(widget.playlistId));
    final existingSongIds = playlist?.songIds.toSet() ?? {};

    var availableSongs = allSongs
        .where((song) => !existingSongIds.contains(song.id))
        .toList();

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      availableSongs = availableSongs.where((song) {
        return song.title.toLowerCase().contains(q) ||
            song.artist.toLowerCase().contains(q);
      }).toList();
    }

    return availableSongs;
  }

  List<LocalVideoModel> _getFilteredMedia(List<LocalVideoModel> source) {
    final playlist = ref.read(playlistByIdProvider(widget.playlistId));
    final existingIds = playlist?.videoIds.toSet() ?? {};

    var available = source
        .where((item) => !existingIds.contains(item.id))
        .toList();

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      available = available.where((item) {
        return item.title.toLowerCase().contains(q) ||
            item.folderName.toLowerCase().contains(q);
      }).toList();
    }

    return available;
  }

  void _toggleSongSelection(int songId) {
    setState(() {
      if (_selectedSongIds.contains(songId)) {
        _selectedSongIds.remove(songId);
      } else {
        _selectedSongIds.add(songId);
      }
    });
  }

  void _toggleMediaSelection(String mediaId) {
    setState(() {
      if (_selectedMediaIds.contains(mediaId)) {
        _selectedMediaIds.remove(mediaId);
      } else {
        _selectedMediaIds.add(mediaId);
      }
    });
  }

  void _confirmSelection() {
    Navigator.of(context).pop(
      MediaPickerResult(
        songIds: _selectedSongIds.toList(),
        videoIds: _selectedMediaIds.toList(),
      ),
    );
  }

  String _formatDuration(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final homeState = ref.watch(homeProvider);

    final backgroundColor = isDarkTheme
        ? const Color(0xff000000)
        : const Color(0xfff3f4f6);
    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final cardColor = isDarkTheme
        ? const Color(0xff1a1a1a)
        : const Color(0xffffffff);
    final hintColor = isDarkTheme ? Colors.grey[500] : Colors.grey[600];
    final secondaryTextColor = isDarkTheme ? Colors.grey[400] : Colors.grey;

    final filteredSongs = _getFilteredSongs();
    final filteredVideos = _getFilteredMedia(homeState.videos);
    final filteredPhotos = _getFilteredMedia(homeState.photos);

    final hintText = switch (_activeTab) {
      _PickerTab.songs => 'Search songs...',
      _PickerTab.videos => 'Search videos...',
      _PickerTab.photos => 'Search photos...',
    };

    return Material(
      color: backgroundColor,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: backgroundColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          leading: IconButton(
            icon: Icon(Icons.close, color: textColor),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Add Media',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 18.sp,
            ),
          ),
          actions: [
            if (_totalSelected > 0)
              TextButton(
                onPressed: _confirmSelection,
                child: Text(
                  'Add ($_totalSelected)',
                  style: TextStyle(
                    color: isDarkTheme ? Colors.white : Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 8.h),
              child: TextField(
                controller: _searchController,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: TextStyle(color: hintColor),
                  prefixIcon: Icon(Icons.search, color: hintColor),
                  filled: true,
                  fillColor: cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),

            SizedBox(
              height: 44.h,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
                children: [
                  FilterButton(
                    text: 'Songs (${filteredSongs.length})',
                    isActive: _activeTab == _PickerTab.songs,
                    onTap: () => setState(() => _activeTab = _PickerTab.songs),
                    isDarkTheme: isDarkTheme,
                  ),
                  SizedBox(width: 8.w),
                  FilterButton(
                    text: 'Videos (${filteredVideos.length})',
                    isActive: _activeTab == _PickerTab.videos,
                    onTap: () => setState(() => _activeTab = _PickerTab.videos),
                    isDarkTheme: isDarkTheme,
                  ),
                  SizedBox(width: 8.w),
                  FilterButton(
                    text: 'Photos (${filteredPhotos.length})',
                    isActive: _activeTab == _PickerTab.photos,
                    onTap: () => setState(() => _activeTab = _PickerTab.photos),
                    isDarkTheme: isDarkTheme,
                  ),
                ],
              ),
            ),

            SizedBox(height: 4.h),

            Expanded(
              child: switch (_activeTab) {
                _PickerTab.songs => _buildSongsList(
                  filteredSongs,
                  isDarkTheme,
                  textColor,
                  secondaryTextColor,
                ),
                _PickerTab.videos => _buildMediaList(
                  filteredVideos,
                  isDarkTheme,
                  textColor,
                  secondaryTextColor,
                  isPhoto: false,
                ),
                _PickerTab.photos => _buildMediaList(
                  filteredPhotos,
                  isDarkTheme,
                  textColor,
                  secondaryTextColor,
                  isPhoto: true,
                ),
              },
            ),
          ],
        ),
        floatingActionButton: _totalSelected > 0
            ? SafeArea(
                child: FloatingActionButton.extended(
                  onPressed: _confirmSelection,
                  backgroundColor: isDarkTheme ? Colors.white : Colors.black,
                  icon: Icon(
                    Icons.add,
                    color: isDarkTheme ? Colors.black : Colors.white,
                  ),
                  label: Text(
                    'Add $_totalSelected ${_totalSelected == 1 ? 'item' : 'items'}',
                    style: TextStyle(
                      color: isDarkTheme ? Colors.black : Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildSongsList(
    List<LocalSongModel> songs,
    bool isDarkTheme,
    Color textColor,
    Color? secondaryTextColor,
  ) {
    if (songs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.music_off_rounded,
              size: 44.sp,
              color: secondaryTextColor,
            ),
            SizedBox(height: 10.h),
            Text(
              _searchQuery.isEmpty
                  ? 'No additional songs available'
                  : 'No songs found',
              style: TextStyle(color: secondaryTextColor, fontSize: 14.sp),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: ModalScrollController.of(context),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        final isSelected = _selectedSongIds.contains(song.id);

        return _buildSelectableTile(
          isSelected: isSelected,
          isDarkTheme: isDarkTheme,
          textColor: textColor,
          secondaryTextColor: secondaryTextColor,
          title: song.title,
          subtitle: '${song.artist} • ${_formatDuration(song.duration)}',
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isDarkTheme
                  ? const Color(0xff2a2a2a)
                  : const Color(0xfff0f0f0),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: QueryArtworkWidget(
                id: song.id,
                type: ArtworkType.AUDIO,
                nullArtworkWidget: Icon(
                  Icons.music_note,
                  color: secondaryTextColor,
                  size: 22.sp,
                ),
              ),
            ),
          ),
          onTap: () => _toggleSongSelection(song.id),
        );
      },
    );
  }

  Widget _buildMediaList(
    List<LocalVideoModel> items,
    bool isDarkTheme,
    Color textColor,
    Color? secondaryTextColor, {
    required bool isPhoto,
  }) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isPhoto ? Icons.hide_image_outlined : Icons.videocam_off_outlined,
              size: 44.sp,
              color: secondaryTextColor,
            ),
            SizedBox(height: 10.h),
            Text(
              _searchQuery.isEmpty
                  ? (isPhoto
                      ? 'No additional photos available'
                      : 'No additional videos available')
                  : (isPhoto ? 'No photos found' : 'No videos found'),
              style: TextStyle(color: secondaryTextColor, fontSize: 14.sp),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: ModalScrollController.of(context),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = _selectedMediaIds.contains(item.id);

        return _buildSelectableTile(
          isSelected: isSelected,
          isDarkTheme: isDarkTheme,
          textColor: textColor,
          secondaryTextColor: secondaryTextColor,
          title: item.title,
          subtitle: isPhoto
              ? '${item.folderName} • Photo'
              : '${item.folderName} • ${item.formattedDuration}',
          leading: VideoThumbnailWidget(
            video: item,
            width: isPhoto ? 50 : 68,
            height: 46,
            borderRadius: 6,
            showDurationBadge: false,
          ),
          onTap: () => _toggleMediaSelection(item.id),
        );
      },
    );
  }

  Widget _buildSelectableTile({
    required bool isSelected,
    required bool isDarkTheme,
    required Color textColor,
    required Color? secondaryTextColor,
    required String title,
    required String subtitle,
    required Widget leading,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 7.h),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: EdgeInsets.all(10.r),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDarkTheme
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.black.withValues(alpha: 0.05))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: isSelected
                ? Border.all(
                    color: isDarkTheme ? Colors.white : Colors.black,
                    width: 1.5,
                  )
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 22.w,
                height: 22.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? (isDarkTheme ? Colors.white : Colors.black)
                      : Colors.transparent,
                  border: Border.all(
                    color: isSelected
                        ? (isDarkTheme ? Colors.white : Colors.black)
                        : (isDarkTheme ? Colors.grey[600]! : Colors.grey[400]!),
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? Icon(
                        Icons.check,
                        size: 14.sp,
                        color: isDarkTheme ? Colors.black : Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: secondaryTextColor,
                        fontSize: 10.sp,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
