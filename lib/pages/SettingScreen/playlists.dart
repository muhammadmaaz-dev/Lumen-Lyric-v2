import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/models/playlist_model.dart';
import 'package:musicapp/pages/SettingScreen/playlist_detail_screen.dart';
import 'package:musicapp/provider/playlist_provider.dart';
import 'package:musicapp/utils/slide_route.dart';
import 'package:musicapp/widgets/antigravity/antigravity_widgets.dart';
import 'package:musicapp/widgets/playlist_dialog.dart';

class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  Future<void> _createPlaylist() async {
    final name = await PlaylistDialog.show(context: context);
    if (name != null && name.isNotEmpty) {
      await ref.read(playlistProvider.notifier).createPlaylist(name);
    }
  }

  void _openPlaylistDetail(PlaylistModel playlist) {
    Navigator.push(
      context,
      SlideRightToLeftRoute(
        page: PlaylistDetailScreen(playlistId: playlist.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playlists = ref.watch(playlistProvider);
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDarkTheme ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AntigravityBackdrop(
        child: Column(
          children: [
            _buildGlassAppBar(textColor),
            Expanded(
              child: playlists.isEmpty
                  ? _buildEmptyState(textColor, isDarkTheme)
                  : _buildPlaylistGrid(playlists, textColor, isDarkTheme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassAppBar(Color textColor) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AntigravityPressable(
              enableHaptics: true,
              pressedScale: 0.9,
              onTap: () => Navigator.pop(context),
              child: GlassSurface(
                width: 40.w,
                height: 40.w,
                borderRadius: 20.r,
                elevated: false,
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: textColor,
                  size: 20.sp,
                ),
              ),
            ),
            Text(
              'Playlists',
              style: TextStyle(
                color: textColor,
                fontSize: 19.sp,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            AntigravityPressable(
              enableHaptics: true,
              pressedScale: 0.9,
              onTap: _createPlaylist,
              child: GlassSurface(
                width: 40.w,
                height: 40.w,
                borderRadius: 20.r,
                elevated: false,
                child: Icon(Icons.add_rounded, color: textColor, size: 22.sp),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(Color textColor, bool isDarkTheme) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28.w),
        child: GlassSurface(
          borderRadius: 24.r,
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 32.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 78.w,
                height: 78.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDarkTheme
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06),
                ),
                child: Icon(
                  Icons.queue_music_rounded,
                  size: 40.sp,
                  color: textColor.withValues(alpha: 0.75),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'No Playlists Yet',
                style: TextStyle(
                  color: textColor,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Tap + to create your first playlist for local audio, videos & photos',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor.withValues(alpha: 0.6),
                  fontSize: 12.5.sp,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaylistGrid(
    List<PlaylistModel> playlists,
    Color textColor,
    bool isDarkTheme,
  ) {
    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 80.h),
      itemCount: playlists.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14.w,
        mainAxisSpacing: 14.h,
        childAspectRatio: 0.84,
      ),
      itemBuilder: (_, index) {
        final playlist = playlists[index];
        return StaggeredEntrance(
          index: index,
          maxStaggerIndex: 8,
          child: AntigravityPressable(
            enableHaptics: true,
            pressedScale: 0.95,
            onTap: () => _openPlaylistDetail(playlist),
            child: GlassSurface(
              borderRadius: 20.r,
              padding: EdgeInsets.all(14.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14.r),
                        color: isDarkTheme
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.black.withValues(alpha: 0.05),
                        border: Border.all(
                          color: isDarkTheme
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.05),
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.queue_music_rounded,
                          size: 44.sp,
                          color: textColor.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    playlist.itemCountLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor.withValues(alpha: 0.55),
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
