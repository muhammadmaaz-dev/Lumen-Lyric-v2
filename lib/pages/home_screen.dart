import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/pages/photo_viewer_screen.dart';
import 'package:musicapp/pages/search_screen.dart';
import 'package:musicapp/pages/video_player_screen.dart';
import 'package:musicapp/provider/home_provider.dart';
import 'package:musicapp/services/storage_permission_service.dart';
import 'package:musicapp/utils/gallery_route.dart';
import 'package:musicapp/utils/slide_route.dart';
import 'package:musicapp/widgets/home_skelton.dart';
import 'package:musicapp/widgets/video_options_sheet.dart';
import 'package:musicapp/widgets/video_thumbnail.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(homeProvider.notifier).fetchLocalVideos();
    });
  }

  static const String _heroPrefix = 'home_media_';

  void _openMediaItem(LocalVideoModel item, List<LocalVideoModel> displayed) {
    final cachedThumb = ref
        .read(homeProvider.notifier)
        .getCachedThumbnail(item.id);
    final rootNav = Navigator.of(context, rootNavigator: true);

    if (item.isPhoto) {
      final photosOnly = displayed.where((m) => m.isPhoto).toList();
      final idx = photosOnly.indexWhere((p) => p.id == item.id);
      rootNav.push(
        GalleryMediaRoute(
          page: PhotoViewerScreen(
            photo: item,
            photos: photosOnly,
            initialIndex: idx >= 0 ? idx : 0,
            initialThumbnailBytes: cachedThumb,
            heroTagPrefix: _heroPrefix,
          ),
        ),
      );
    } else {
      final videosOnly = displayed.where((m) => m.isVideo).toList();
      final idx = videosOnly.indexWhere((v) => v.id == item.id);
      rootNav.push(
        GalleryMediaRoute(
          page: VideoPlayerScreen(
            video: item,
            playlist: videosOnly,
            initialIndex: idx >= 0 ? idx : 0,
            initialThumbnailBytes: cachedThumb,
            heroTagPrefix: _heroPrefix,
          ),
        ),
      );
    }
  }

  void _showMediaOptions(
    LocalVideoModel item,
    List<LocalVideoModel> displayed,
  ) {
    HapticFeedback.mediumImpact();
    VideoOptionsSheet.show(
      context,
      video: item,
      onPlay: () => _openMediaItem(item, displayed),
    );
  }

  @override
  Widget build(BuildContext context) {
    final homeState = ref.watch(homeProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtitleColor = isDark ? Colors.white60 : Colors.black54;
    final displayedItems = homeState.filteredMedia;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: homeState.isLoading
          ? null
          : AppBar(
              backgroundColor: theme.appBarTheme.backgroundColor,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: false,
              toolbarHeight: 62.h,
              titleSpacing: 18.w,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Home',
                    style: TextStyle(
                      color: theme.textTheme.headlineLarge?.color,
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                      height: 1.15,
                    ),
                  ),
                  if (homeState.hasPermission)
                    Padding(
                      padding: EdgeInsets.only(top: 2.h),
                      child: Text(
                        homeState.itemCountLabel,
                        style: TextStyle(
                          color: subtitleColor,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: IconButton(
                    icon: Icon(
                      Icons.search,
                      color: theme.iconTheme.color,
                      size: 22.sp,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        SlideRightToLeftRoute(
                          page: SearchScreen(
                            initialShowVideos: homeState.showVideos,
                            initialShowPhotos: homeState.showPhotos,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      body: SafeArea(
        top: false,
        child: homeState.isLoading
            ? const HomeSkeleton()
            : !homeState.hasPermission
            ? _buildPermissionState(context, homeState, theme, isDark)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Minimalist Videos & Photos Toggle Filter Pills
                  _buildFilterBar(homeState, isDark),

                  // Dense 4-Column Media Grid or Empty State
                  Expanded(
                    child: displayedItems.isEmpty
                        ? _buildEmptyState(context, homeState, theme, isDark)
                        : RefreshIndicator(
                            onRefresh: () =>
                                ref.read(homeProvider.notifier).refresh(),
                            color: theme.primaryColor,
                            backgroundColor: theme.cardColor,
                            child: GridView.builder(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: EdgeInsets.fromLTRB(
                                2.w,
                                2.h,
                                2.w,
                                80.h,
                              ),
                              itemCount: displayedItems.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4,
                                    crossAxisSpacing: 2.0,
                                    mainAxisSpacing: 2.0,
                                    childAspectRatio: 1.0,
                                  ),
                              itemBuilder: (context, index) {
                                final item = displayedItems[index];
                                return RepaintBoundary(
                                  child: GestureDetector(
                                    onTap: () =>
                                        _openMediaItem(item, displayedItems),
                                    onLongPress: () =>
                                        _showMediaOptions(item, displayedItems),
                                    child: Hero(
                                      tag: '$_heroPrefix${item.id}',
                                      flightShuttleBuilder:
                                          (
                                            flightContext,
                                            animation,
                                            flightDirection,
                                            fromHeroContext,
                                            toHeroContext,
                                          ) {
                                            final thumb = ref
                                                .read(homeProvider.notifier)
                                                .getCachedThumbnail(item.id);
                                            if (thumb != null) {
                                              return ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(2.r),
                                                child: Image.memory(
                                                  thumb,
                                                  fit: BoxFit.cover,
                                                  gaplessPlayback: true,
                                                ),
                                              );
                                            }
                                            return Material(
                                              type: MaterialType.transparency,
                                              child: toHeroContext.widget,
                                            );
                                          },
                                      child: VideoThumbnailWidget(
                                        key: ValueKey(item.id),
                                        video: item,
                                        borderRadius: 2.r,
                                        showDurationBadge: item.isVideo,
                                        compactBadge: true,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildFilterBar(HomeState homeState, bool isDark) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 10.h),
      child: Row(
        children: [
          _MediaTogglePill(
            label: 'Videos',
            icon: homeState.showVideos
                ? Icons.videocam_rounded
                : Icons.videocam_outlined,
            isActive: homeState.showVideos,
            isDark: isDark,
            onTap: () => ref.read(homeProvider.notifier).toggleVideos(),
          ),
          SizedBox(width: 10.w),
          _MediaTogglePill(
            label: 'Photos',
            icon: homeState.showPhotos
                ? Icons.photo_rounded
                : Icons.photo_outlined,
            isActive: homeState.showPhotos,
            isDark: isDark,
            onTap: () => ref.read(homeProvider.notifier).togglePhotos(),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionState(
    BuildContext context,
    HomeState homeState,
    ThemeData theme,
    bool isDark,
  ) {
    final isPermanent = homeState.isPermanentlyDenied;
    final textColor = isDark ? Colors.white : Colors.black;
    final subColor = isDark ? Colors.grey[400] : Colors.grey[600];

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96.w,
              height: 96.w,
              decoration: BoxDecoration(
                color: theme.cardColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.perm_media_outlined,
                size: 46.sp,
                color: textColor.withValues(alpha: 0.75),
              ),
            ),
            SizedBox(height: 22.h),
            Text(
              'Media Access Required',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 21.sp,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 10.h),
            Text(
              isPermanent
                  ? 'Media permission is disabled. Open Settings to allow Lumen Lyric to display your local videos and photos.'
                  : 'Allow access to your device videos and photos to browse and view local media offline.',
              style: TextStyle(color: subColor, fontSize: 13.sp, height: 1.5),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 28.h),
            ElevatedButton(
              onPressed: () async {
                if (isPermanent) {
                  await StoragePermissionService.instance.openSettings();
                } else {
                  await ref
                      .read(homeProvider.notifier)
                      .fetchLocalVideos(
                        forceRefresh: true,
                        requestPermission: true,
                      );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? Colors.white : Colors.black,
                foregroundColor: isDark ? Colors.black : Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 14.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
                elevation: 0,
              ),
              child: Text(
                isPermanent ? 'Open Settings' : 'Grant Permission',
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600),
              ),
            ),
            if (isPermanent) ...[
              SizedBox(height: 12.h),
              TextButton(
                onPressed: () => ref.read(homeProvider.notifier).refresh(),
                child: Text(
                  'Check Again',
                  style: TextStyle(color: subColor, fontSize: 13.sp),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    HomeState homeState,
    ThemeData theme,
    bool isDark,
  ) {
    final textColor = isDark ? Colors.white : Colors.black;
    final subColor = isDark ? Colors.grey[400] : Colors.grey[600];

    final IconData emptyIcon;
    final String emptyTitle;
    final String emptySubtitle;

    if (homeState.errorMessage != null) {
      emptyIcon = Icons.error_outline_rounded;
      emptyTitle = 'Something Went Wrong';
      emptySubtitle = homeState.errorMessage!;
    } else if (homeState.showVideos && !homeState.showPhotos) {
      emptyIcon = Icons.videocam_off_outlined;
      emptyTitle = 'No Local Videos Found';
      emptySubtitle =
          'Videos stored on your device will appear here automatically. Pull down to refresh.';
    } else if (!homeState.showVideos && homeState.showPhotos) {
      emptyIcon = Icons.hide_image_outlined;
      emptyTitle = 'No Local Photos Found';
      emptySubtitle =
          'Photos stored on your device will appear here automatically. Pull down to refresh.';
    } else {
      emptyIcon = Icons.perm_media_outlined;
      emptyTitle = 'No Local Media Found';
      emptySubtitle =
          'Videos and photos stored on your device will appear here automatically. Pull down to refresh.';
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(homeProvider.notifier).refresh(),
      color: theme.primaryColor,
      backgroundColor: theme.cardColor,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: 110.h),
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 28.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 96.w,
                    height: 96.w,
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      emptyIcon,
                      size: 46.sp,
                      color: textColor.withValues(alpha: 0.65),
                    ),
                  ),
                  SizedBox(height: 22.h),
                  Text(
                    emptyTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 20.sp,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    emptySubtitle,
                    style: TextStyle(
                      color: subColor,
                      fontSize: 13.sp,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 24.h),
                  ElevatedButton(
                    onPressed: () => ref.read(homeProvider.notifier).refresh(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white : Colors.black,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: 28.w,
                        vertical: 12.h,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Refresh',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaTogglePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;

  const _MediaTogglePill({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isActive
        ? (isDark ? Colors.white : Colors.black)
        : (isDark ? const Color(0xFF1A1A1A) : Colors.white);
    final fgColor = isActive
        ? (isDark ? Colors.black : Colors.white)
        : (isDark ? Colors.grey[400]! : Colors.black54);
    final borderColor = isActive
        ? Colors.transparent
        : (isDark ? Colors.white12 : Colors.black12);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15.sp, color: fgColor),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                color: fgColor,
                fontSize: 12.sp,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
