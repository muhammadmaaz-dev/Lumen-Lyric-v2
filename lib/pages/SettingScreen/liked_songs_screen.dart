import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/widgets/bottom_sheet_lib.dart' show SongOptionsWidget;
import 'package:musicapp/widgets/custom_text_field.dart';
import 'package:musicapp/widgets/floating_mini_player.dart';
import 'package:musicapp/widgets/song_tile.dart';

class LikedSongsScreen extends StatefulWidget {
  const LikedSongsScreen({super.key});

  @override
  State<LikedSongsScreen> createState() => _LikedSongsScreenState();
}

class _LikedSongsScreenState extends State<LikedSongsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final controller = AudioController.instance;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (controller.songs.value.isEmpty) {
      controller.loadSongs();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LocalSongModel> _getFilteredLikedSongs(List<LocalSongModel> allSongs) {
    final likedSongs = allSongs.where((song) => song.isLiked == true).toList();

    if (_searchQuery.isEmpty) {
      return likedSongs;
    }

    final query = _searchQuery.toLowerCase();
    return likedSongs.where((song) {
      return song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDarkTheme
        ? const Color(0xff000000)
        : const Color(0xfff3f4f6);
    final textColor = isDarkTheme ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: backgroundColor,

      body: Stack(
        children: [
          Column(
            children: [
              _buildAppBar(textColor, backgroundColor),

              Expanded(
                child: ValueListenableBuilder<List<LocalSongModel>>(
                  valueListenable: controller.songs,
                  builder: (context, allSongs, _) {
                    final likedSongs = _getFilteredLikedSongs(allSongs);

                    if (likedSongs.isEmpty) {
                      return _buildEmptyState(textColor, isDarkTheme);
                    }

                    return CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 15.w),
                            child: Column(
                              children: [
                                SizedBox(height: 14.h),
                                CustomTextField(
                                  hintText: 'Search liked songs',
                                  prefixIcon: Icons.search,
                                  onPrefixTap: () {},
                                  isDarkTheme: isDarkTheme,
                                  onChanged: (value) {
                                    setState(() {
                                      _searchQuery = value;
                                    });
                                  },
                                ),
                                SizedBox(height: 14.h),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.favorite,
                                          color: Colors.red,
                                          size: 18.sp,
                                        ),
                                        SizedBox(width: 7.w),
                                        Text(
                                          '${likedSongs.length} Songs',
                                          style: TextStyle(
                                            color: textColor,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 12.sp,
                                          ),
                                        ),
                                      ],
                                    ),

                                    if (likedSongs.isNotEmpty)
                                      _buildPlayAllButton(
                                        allSongs,
                                        likedSongs,
                                        isDarkTheme,
                                      ),
                                  ],
                                ),
                                SizedBox(height: 18.h),
                              ],
                            ),
                          ),
                        ),

                        ValueListenableBuilder<int>(
                          valueListenable:
                              AudioController.instance.currentIndex,
                          builder: (context, currentIndex, _) {
                            return ValueListenableBuilder<List<LocalSongModel>>(
                              valueListenable: AudioController.instance.songs,
                              builder: (context, allSongs, _) {
                                return SliverPadding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 15.w,
                                  ),
                                  sliver: SliverList(
                                    delegate: SliverChildBuilderDelegate((
                                      context,
                                      index,
                                    ) {
                                      final song = likedSongs[index];
                                      final isPlaying =
                                          song.id ==
                                          AudioController
                                              .instance
                                              .currentsong
                                              ?.id;

                                      return SongTile(
                                        key: ValueKey(song.id),
                                        title: song.title,
                                        artist: song.artist,
                                        duration: song.duration,
                                        songId: song.id,
                                        isPlaying: isPlaying,
                                        imageUrl: song.artworkUrl,
                                        onTap: () {
                                          controller.playFromPlaylist(
                                            likedSongs,
                                            index,
                                          );
                                          FocusScope.of(context).unfocus();
                                        },
                                        onMenuTap: () {
                                          showModalBottomSheet(
                                            context: context,
                                            isScrollControlled: true,
                                            backgroundColor: Colors.transparent,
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
                                        isDarkTheme: isDarkTheme,
                                      );
                                    }, childCount: likedSongs.length),
                                  ),
                                );
                              },
                            );
                          },
                        ),

                        SliverToBoxAdapter(child: SizedBox(height: 88.h)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),

          // Floating Mini Player
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.paddingOf(context).bottom + 12.h,
            child: const FloatingMiniPlayer(),
          ),
        ],
      ),
    );
  }

  /// Build the custom app bar with back button and title
  Widget _buildAppBar(Color textColor, Color backgroundColor) {
    return SafeArea(
      bottom: false,
      child: Container(
        color: backgroundColor,
        padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 7.h),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Back button on left
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                icon: Icon(Icons.arrow_back, color: textColor),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            // Title in center
            Text(
              'Liked Songs',
              style: TextStyle(
                color: textColor,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build empty state widget
  Widget _buildEmptyState(Color textColor, bool isDarkTheme) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(28.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 106.w,
              height: 106.h,
              decoration: BoxDecoration(
                color: isDarkTheme
                    ? const Color(0xff1a1a1a)
                    : const Color(0xffe5e7eb),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.favorite_border,
                size: 53.sp,
                color: isDarkTheme ? Colors.grey[600] : Colors.grey[400],
              ),
            ),
            SizedBox(height: 21.h),
            Text(
              _searchQuery.isEmpty ? 'No Liked Songs Yet' : 'No Results Found',
              style: TextStyle(
                color: textColor,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              _searchQuery.isEmpty
                  ? 'Songs you like will appear here.\nTap the heart icon on any song to add it.'
                  : 'Try searching with different keywords.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDarkTheme ? Colors.grey[400] : Colors.grey[600],
                fontSize: 12.sp,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build play all button
  Widget _buildPlayAllButton(
    List<LocalSongModel> allSongs,
    List<LocalSongModel> likedSongs,
    bool isDarkTheme,
  ) {
    return GestureDetector(
      onTap: () {
        if (likedSongs.isNotEmpty) {
          // Play from liked songs queue starting from first song
          controller.playFromPlaylist(likedSongs, 0);
        }
        FocusScope.of(context).unfocus();
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 7.h),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xffFF6B6B), Color(0xffFF8E8E)],
          ),
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_arrow, color: Colors.white, size: 18.sp),
            SizedBox(width: 3.w),
            Text(
              'Play All',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
