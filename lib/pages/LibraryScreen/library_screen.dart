import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/services/storage_permission_service.dart';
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
    if (AudioController.instance.songs.value.isEmpty) {
      AudioController.instance.loadSongs();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDarkTheme
        ? const Color(0xff000000)
        : const Color(0xfff3f4f6);
    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final controller = AudioController.instance;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 14.h),
                  CustomTextField(
                    controller: _searchController,
                    hintText: 'Search songs...',
                    prefixIcon: Icons.search,
                    isDarkTheme: isDarkTheme,
                    suffixIcon: _searchQuery.isNotEmpty ? Icons.close : null,
                    onSuffixTap: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                      FocusScope.of(context).unfocus();
                    },
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                  SizedBox(height: 10.h),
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
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                slivers: [
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 14.w,
                                        vertical: 10.h,
                                      ),
                                      child: Row(
                                        children: [
                                          FilterButton(
                                            text: 'Local Media',
                                            isActive: true,
                                            onTap: () {},
                                            isDarkTheme: isDarkTheme,
                                          ),
                                          const Spacer(),
                                          Text(
                                            '${displaySongs.length} Songs',
                                            style: TextStyle(
                                              color: textColor,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 12.sp,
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
                                      child: SizedBox(
                                        height: 260.h,
                                        child: Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.music_off_rounded,
                                                size: 48.sp,
                                                color: textColor.withValues(
                                                  alpha: 0.4,
                                                ),
                                              ),
                                              SizedBox(height: 12.h),
                                              Text(
                                                _searchQuery.isNotEmpty
                                                    ? 'No results for "$_searchQuery"'
                                                    : 'No Songs Found',
                                                style: TextStyle(
                                                  color: textColor,
                                                  fontSize: 15.sp,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              SizedBox(height: 6.h),
                                              Text(
                                                _searchQuery.isNotEmpty
                                                    ? 'Try searching with a different keyword.'
                                                    : 'Audio files on your device will appear here.',
                                                style: TextStyle(
                                                  color: textColor.withValues(
                                                    alpha: 0.6,
                                                  ),
                                                  fontSize: 12.sp,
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
                                        delegate: SliverChildBuilderDelegate((
                                          context,
                                          index,
                                        ) {
                                          final song = displaySongs[index];
                                          final isPlaying =
                                              song.id ==
                                              controller.currentsong?.id;

                                          return SongTile(
                                            key: ValueKey(song.id),
                                            title: song.title,
                                            artist: song.artist,
                                            duration: song.duration,
                                            songId: song.id,
                                            imageUrl: song.artworkUrl,
                                            isDarkTheme: isDarkTheme,
                                            isPlaying: isPlaying,
                                            onTap: () {
                                              final originalIndex = allSongs
                                                  .indexOf(song);
                                              controller.playSong(
                                                originalIndex,
                                              );
                                              FocusScope.of(context).unfocus();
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
                                                      imageUrl: song.artworkUrl,
                                                    ),
                                              );
                                              FocusScope.of(context).unfocus();
                                            },
                                          );
                                        }, childCount: displaySongs.length),
                                      ),
                                    ),
                                  SliverToBoxAdapter(
                                    child: SizedBox(height: 76.h),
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
    );
  }

  Widget _buildPermissionEmptyState({
    required bool isDarkTheme,
    required Color textColor,
    required bool isPermanent,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 64.h),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 86.w,
            height: 86.w,
            decoration: BoxDecoration(
              color: isDarkTheme
                  ? const Color(0xFF1A1A1A)
                  : const Color(0xFFE5E7EB),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.library_music_outlined,
              size: 40.sp,
              color: textColor.withValues(alpha: 0.7),
            ),
          ),
          SizedBox(height: 18.h),
          Text(
            'Audio Access Required',
            style: TextStyle(
              color: textColor,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Grant local audio permission to view and play music stored on your device.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textColor.withValues(alpha: 0.6),
              fontSize: 13.sp,
              height: 1.45,
            ),
          ),
          SizedBox(height: 22.h),
          ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: isDarkTheme ? Colors.white : Colors.black,
              foregroundColor: isDarkTheme ? Colors.black : Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.r),
              ),
              elevation: 0,
            ),
            child: Text(
              isPermanent ? 'Open Settings' : 'Grant Permission',
              style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
