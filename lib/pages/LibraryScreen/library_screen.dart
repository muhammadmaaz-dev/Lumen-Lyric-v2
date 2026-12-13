import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/services/storage_permission_service.dart';
import 'package:musicapp/widgets/antigravity/antigravity_widgets.dart';
import 'package:musicapp/widgets/bottom_sheet_lib.dart' show SongOptionsWidget;
import 'package:musicapp/widgets/custom_text_field.dart';
import 'package:musicapp/widgets/filter_button.dart';
import 'package:musicapp/widgets/song_tile.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0.0);
  String _searchQuery = '';

  List<LocalSongModel> _getFilteredSongs(List<LocalSongModel> allSongs) {
    if (_searchQuery.isEmpty) return allSongs;
    final query = _searchQuery.toLowerCase();
    return allSongs.where((song) {
      return song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.hasClients) {
        _scrollOffset.value = _scrollController.offset;
      }
    });
    if (AudioController.instance.songs.value.isEmpty) {
      AudioController.instance.loadSongs();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final subColor = isDarkTheme ? Colors.white60 : Colors.black54;
    final controller = AudioController.instance;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AntigravityBackdrop(
        scrollOffset: _scrollOffset,
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 12.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Local Media',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 27.sp,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        ValueListenableBuilder<List<LocalSongModel>>(
                          valueListenable: controller.songs,
                          builder: (_, songs, __) {
                            if (songs.isEmpty) return const SizedBox.shrink();
                            return AntigravityPressable(
                              enableHaptics: true,
                              pressedScale: 0.92,
                              onTap: controller.shuffleAllSongs,
                              child: GlassSurface(
                                width: 40.w,
                                height: 40.w,
                                borderRadius: 20.r,
                                enableBlur: true,
                                blurSigma: 12,
                                child: Center(
                                  child: Icon(
                                    Icons.shuffle_rounded,
                                    color: textColor,
                                    size: 19.sp,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    CustomTextField(
                      controller: _searchController,
                      hintText: 'Search local songs...',
                      prefixIcon: Icons.search_rounded,
                      isDarkTheme: isDarkTheme,
                      suffixIcon: _searchQuery.isNotEmpty
                          ? Icons.close_rounded
                          : null,
                      onSuffixTap: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                        FocusScope.of(context).unfocus();
                      },
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                    ),
                    SizedBox(height: 8.h),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<MediaPermissionState>(
                valueListenable: controller.audioPermissionState,
                builder: (context, permState, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: controller.isLoadingSongs,
                    builder: (context, isLoading, _) {
                      return ValueListenableBuilder<int>(
                        valueListenable: controller.currentIndex,
                        builder: (context, currentIndex, _) {
                          return ValueListenableBuilder<List<LocalSongModel>>(
                            valueListenable: controller.songs,
                            builder: (context, allSongs, _) {
                              final displaySongs = _getFilteredSongs(allSongs);

                              return RefreshIndicator(
                                onRefresh: () => controller.loadSongs(),
                                color: textColor,
                                backgroundColor: isDarkTheme
                                    ? const Color(0xFF1A1A1A)
                                    : Colors.white,
                                child: CustomScrollView(
                                  controller: _scrollController,
                                  physics: const AlwaysScrollableScrollPhysics(
                                    parent: BouncingScrollPhysics(),
                                  ),
                                  slivers: [
                                    SliverToBoxAdapter(
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16.w,
                                          vertical: 10.h,
                                        ),
                                        child: Row(
                                          children: [
                                            FilterButton(
                                              text: 'Songs',
                                              isActive: true,
                                              onTap: () {},
                                              isDarkTheme: isDarkTheme,
                                            ),
                                            const Spacer(),
                                            GlassSurface(
                                              borderRadius: 14.r,
                                              elevated: false,
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 12.w,
                                                vertical: 6.h,
                                              ),
                                              child: Text(
                                                '${displaySongs.length} ${displaySongs.length == 1 ? 'Song' : 'Songs'}',
                                                style: TextStyle(
                                                  color: subColor,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 11.5.sp,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (isLoading && allSongs.isEmpty)
                                      SliverToBoxAdapter(
                                        child: SizedBox(
                                          height: 240.h,
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              color: textColor,
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        ),
                                      )
                                    else if (permState !=
                                            MediaPermissionState.granted &&
                                        allSongs.isEmpty)
                                      SliverToBoxAdapter(
                                        child: _buildPermissionEmptyState(
                                          isDarkTheme: isDarkTheme,
                                          textColor: textColor,
                                          subColor: subColor,
                                          isPermanent:
                                              permState ==
                                              MediaPermissionState
                                                  .permanentlyDenied,
                                          onPressed: () async {
                                            if (permState ==
                                                MediaPermissionState
                                                    .permanentlyDenied) {
                                              await StoragePermissionService
                                                  .instance
                                                  .openSettings();
                                            } else {
                                              await controller.loadSongs(
                                                requestPermission: true,
                                              );
                                            }
                                          },
                                        ),
                                      )
                                    else if (displaySongs.isEmpty)
                                      SliverToBoxAdapter(
                                        child: Padding(
                                          padding: EdgeInsets.fromLTRB(
                                            24.w,
                                            48.h,
                                            24.w,
                                            0,
                                          ),
                                          child: GlassSurface(
                                            borderRadius: 24.r,
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 24.w,
                                              vertical: 30.h,
                                            ),
                                            child: Column(
                                              children: [
                                                Icon(
                                                  Icons.music_off_rounded,
                                                  size: 44.sp,
                                                  color: textColor.withValues(
                                                    alpha: 0.45,
                                                  ),
                                                ),
                                                SizedBox(height: 12.h),
                                                Text(
                                                  _searchQuery.isNotEmpty
                                                      ? 'No results for "$_searchQuery"'
                                                      : 'No Songs Found',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: textColor,
                                                    fontSize: 16.sp,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                SizedBox(height: 6.h),
                                                Text(
                                                  _searchQuery.isNotEmpty
                                                      ? 'Try searching with a different keyword.'
                                                      : 'Audio files on your device will appear here.',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: subColor,
                                                    fontSize: 12.5.sp,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                    else
                                      SliverPadding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16.w,
                                        ),
                                        sliver: SliverList(
                                          delegate: SliverChildBuilderDelegate(
                                            (context, index) {
                                              final song = displaySongs[index];
                                              final isPlaying =
                                                  song.id ==
                                                  controller.currentsong?.id;

                                              return StaggeredEntrance(
                                                index: index,
                                                maxStaggerIndex: 10,
                                                stepDelay: const Duration(
                                                  milliseconds: 30,
                                                ),
                                                child: SongTile(
                                                  key: ValueKey(song.id),
                                                  title: song.title,
                                                  artist: song.artist,
                                                  duration: song.duration,
                                                  songId: song.id,
                                                  imageUrl: song.artworkUrl,
                                                  isDarkTheme: isDarkTheme,
                                                  isPlaying: isPlaying,
                                                  onTap: () {
                                                    final originalIndex =
                                                        allSongs.indexOf(song);
                                                    controller.playSong(
                                                      originalIndex,
                                                    );
                                                    FocusScope.of(
                                                      context,
                                                    ).unfocus();
                                                  },
                                                  onMenuTap: () {
                                                    showModalBottomSheet(
                                                      context: context,
                                                      isScrollControlled: true,
                                                      backgroundColor:
                                                          Colors.transparent,
                                                      builder: (context) =>
                                                          SongOptionsWidget(
                                                            songId: song.id,
                                                            title: song.title,
                                                            artist: song.artist,
                                                            filePath: song.uri,
                                                            imageUrl:
                                                                song.artworkUrl,
                                                          ),
                                                    );
                                                    FocusScope.of(
                                                      context,
                                                    ).unfocus();
                                                  },
                                                ),
                                              );
                                            },
                                            childCount: displaySongs.length,
                                          ),
                                        ),
                                      ),
                                    SliverToBoxAdapter(
                                      child: SizedBox(height: 160.h),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionEmptyState({
    required bool isDarkTheme,
    required Color textColor,
    required Color subColor,
    required bool isPermanent,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24.w, 40.h, 24.w, 0),
      child: GlassSurface(
        borderRadius: 24.r,
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 30.h),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 78.w,
              height: 78.w,
              decoration: BoxDecoration(
                color: isDarkTheme
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.library_music_outlined,
                size: 36.sp,
                color: textColor.withValues(alpha: 0.8),
              ),
            ),
            SizedBox(height: 18.h),
            Text(
              'Audio Access Required',
              style: TextStyle(
                color: textColor,
                fontSize: 18.sp,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Grant local audio permission to view and play music stored on your device.',
              textAlign: TextAlign.center,
              style: TextStyle(color: subColor, fontSize: 13.sp, height: 1.45),
            ),
            SizedBox(height: 22.h),
            AntigravityPressable(
              enableHaptics: true,
              onTap: onPressed,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 26.w, vertical: 13.h),
                decoration: BoxDecoration(
                  color: isDarkTheme ? Colors.white : Colors.black,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Text(
                  isPermanent ? 'Open Settings' : 'Grant Permission',
                  style: TextStyle(
                    color: isDarkTheme ? Colors.black : Colors.white,
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
