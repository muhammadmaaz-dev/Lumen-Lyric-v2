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
import 'package:musicapp/widgets/antigravity/antigravity_widgets.dart';
import 'package:musicapp/widgets/home_skelton.dart';
import 'package:musicapp/widgets/video_options_sheet.dart';
import 'package:musicapp/widgets/video_thumbnail.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.hasClients) {
        _scrollOffset.value = _scrollController.offset;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(homeProvider.notifier).fetchLocalVideos();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  Alignment _alignmentFromTileContext(BuildContext? tileContext) {
    if (tileContext == null) return Alignment.center;
    final renderObject = tileContext.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      final screenSize = MediaQuery.sizeOf(context);
      if (screenSize.width > 0 && screenSize.height > 0) {
        final center = renderObject.localToGlobal(
          renderObject.size.center(Offset.zero),
        );
        final ax = ((center.dx / screenSize.width) * 2.0 - 1.0).clamp(-1.0, 1.0);
        final ay = ((center.dy / screenSize.height) * 2.0 - 1.0).clamp(
          -1.0,
          1.0,
        );
        return Alignment(ax, ay);
      }
    }
    return Alignment.center;
  }

  void _openMediaItem(
    LocalVideoModel item,
    List<LocalVideoModel> displayed, {
    BuildContext? tileContext,
  }) {
    final cachedThumb = ref
        .read(homeProvider.notifier)
        .getCachedThumbnail(item.id);
    final rootNav = Navigator.of(context, rootNavigator: true);
    final origin = _alignmentFromTileContext(tileContext);

    if (item.isPhoto) {
      final photosOnly = displayed.where((m) => m.isPhoto).toList();
      final idx = photosOnly.indexWhere((p) => p.id == item.id);
      rootNav.push(
        GalleryMediaRoute(
          originAlignment: origin,
          page: PhotoViewerScreen(
            photo: item,
            photos: photosOnly,
            initialIndex: idx >= 0 ? idx : 0,
            initialThumbnailBytes: cachedThumb,
          ),
        ),
      );
    } else {
      final videosOnly = displayed.where((m) => m.isVideo).toList();
      final idx = videosOnly.indexWhere((v) => v.id == item.id);
      rootNav.push(
        GalleryMediaRoute(
          originAlignment: origin,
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
    final textColor = isDark ? Colors.white : Colors.black;
    final subtitleColor = isDark ? Colors.white60 : Colors.black54;
    final displayedItems = homeState.filteredMedia;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AntigravityBackdrop(
        scrollOffset: _scrollOffset,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Spatial Floating Header (renders immediately on frame 1)
              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 12.h, 16.w, 8.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Home',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 27.sp,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                              height: 1.1,
                            ),
                          ),
                          if (homeState.hasPermission || homeState.isLoading)
                            Padding(
                              padding: EdgeInsets.only(top: 4.h),
                              child: Row(
                                children: [
                                  Container(
                                    width: 6.w,
                                    height: 6.w,
                                    decoration: BoxDecoration(
                                      color: textColor.withValues(alpha: 0.7),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  SizedBox(width: 6.w),
                                  Text(
                                    homeState.isLoading
                                        ? 'Loading media...'
                                        : homeState.itemCountLabel,
                                    style: TextStyle(
                                      color: subtitleColor,
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Floating Frosted Glass Search Orb
                    AntigravityPressable(
                      enableHaptics: true,
                      pressedScale: 0.92,
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          SlideRightToLeftRoute(
                            page: SearchScreen(
                              initialShowVideos: homeState.showVideos,
                              initialShowPhotos: homeState.showPhotos,
                            ),
                          ),
                        );
                      },
                      child: GlassSurface(
                        width: 42.w,
                        height: 42.w,
                        borderRadius: 21.r,
                        enableBlur: true,
                        blurSigma: 14,
                        elevated: true,
                        child: Center(
                          child: Icon(
                            Icons.search_rounded,
                            color: textColor,
                            size: 21.sp,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (homeState.isLoading) ...[
                _buildFilterBar(homeState, isDark),
                const Expanded(child: HomeSkeleton()),
              ] else if (!homeState.hasPermission)
                Expanded(
                  child: _buildPermissionState(
                    context,
                    homeState,
                    theme,
                    isDark,
                  ),
                )
              else ...[
                // Floating Glass Videos & Photos Toggle Pills
                _buildFilterBar(homeState, isDark),

                // Date-Grouped 4-Column Sliver Media Grid or Glass Empty Card
                Expanded(
                  child: displayedItems.isEmpty
                      ? _buildEmptyState(context, homeState, theme, isDark)
                      : _buildDateGroupedGrid(
                          context: context,
                          sections: homeState.groupedFilteredMedia,
                          allDisplayedItems: displayedItems,
                          textColor: textColor,
                          subtitleColor: subtitleColor,
                          isDark: isDark,
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateGroupedGrid({
    required BuildContext context,
    required List<MediaDateSection> sections,
    required List<LocalVideoModel> allDisplayedItems,
    required Color textColor,
    required Color subtitleColor,
    required bool isDark,
  }) {
    final slivers = <Widget>[];
    int runningTileIndex = 0;

    for (int sIndex = 0; sIndex < sections.length; sIndex++) {
      final section = sections[sIndex];
      final sectionStartIndex = runningTileIndex;
      runningTileIndex += section.items.length;

      // Chronological Date Header (Left: Today / Yesterday / Date, Right: dynamic count)
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16.w,
              sIndex == 0 ? 4.h : 18.h,
              16.w,
              8.h,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  section.title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  section.countSummary,
                  style: TextStyle(
                    color: subtitleColor,
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // Tight 4-Column Square Grid for this date section
      slivers.add(
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 2.w),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 2.0,
              mainAxisSpacing: 2.0,
              childAspectRatio: 1.0,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final item = section.items[index];
                final globalIndex = sectionStartIndex + index;

                return RepaintBoundary(
                  child: StaggeredEntrance(
                    index: globalIndex,
                    maxStaggerIndex: 15,
                    stepDelay: const Duration(milliseconds: 20),
                    duration: const Duration(milliseconds: 260),
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: Builder(
                        builder: (tileContext) => AntigravityPressable(
                          pressedScale: 0.94,
                          onTap: () => _openMediaItem(
                            item,
                            allDisplayedItems,
                            tileContext: tileContext,
                          ),
                          onLongPress: () =>
                              _showMediaOptions(item, allDisplayedItems),
                          child: VideoThumbnailWidget(
                            key: ValueKey(item.id),
                            video: item,
                            borderRadius: 3.r,
                            showDurationBadge: item.isVideo,
                            compactBadge: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
              childCount: section.items.length,
            ),
          ),
        ),
      );
    }

    // Bottom clearance above floating glass dock & mini-player
    slivers.add(SliverToBoxAdapter(child: SizedBox(height: 156.h)));

    return RefreshIndicator(
      onRefresh: () => ref.read(homeProvider.notifier).refresh(),
      color: textColor,
      backgroundColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: slivers,
      ),
    );
  }

  Widget _buildFilterBar(HomeState homeState, bool isDark) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 12.h),
      child: Row(
        children: [
          _AntigravityMediaPill(
            label: 'Videos',
            icon: homeState.showVideos
                ? Icons.videocam_rounded
                : Icons.videocam_outlined,
            isActive: homeState.showVideos,
            isDark: isDark,
            onTap: () => ref.read(homeProvider.notifier).toggleVideos(),
          ),
          SizedBox(width: 10.w),
          _AntigravityMediaPill(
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
    final subColor = isDark ? Colors.white60 : Colors.black54;

    return Center(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 90.h),
        child: GlassSurface(
          borderRadius: 26.r,
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 30.h),
          enableBlur: true,
          blurSigma: 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82.w,
                height: 82.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.16)
                        : Colors.black.withValues(alpha: 0.08),
                  ),
                ),
                child: Icon(
                  Icons.perm_media_outlined,
                  size: 38.sp,
                  color: textColor,
                ),
              ),
              SizedBox(height: 20.h),
              Text(
                'Media Access Required',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 20.sp,
                  letterSpacing: -0.3,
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
              SizedBox(height: 24.h),
              AntigravityPressable(
                enableHaptics: true,
                onTap: () async {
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
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white : Colors.black,
                    borderRadius: BorderRadius.circular(16.r),
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? Colors.white : Colors.black)
                            .withValues(alpha: 0.18),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Text(
                    isPermanent ? 'Open Settings' : 'Grant Permission',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? Colors.black : Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (isPermanent) ...[
                SizedBox(height: 10.h),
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
    final subColor = isDark ? Colors.white60 : Colors.black54;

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
      color: textColor,
      backgroundColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: 90.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: GlassSurface(
              borderRadius: 24.r,
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 28.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 78.w,
                    height: 78.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.06),
                    ),
                    child: Icon(
                      emptyIcon,
                      size: 38.sp,
                      color: textColor.withValues(alpha: 0.75),
                    ),
                  ),
                  SizedBox(height: 18.h),
                  Text(
                    emptyTitle,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 19.sp,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    emptySubtitle,
                    style: TextStyle(
                      color: subColor,
                      fontSize: 13.sp,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 20.h),
                  AntigravityPressable(
                    enableHaptics: true,
                    onTap: () => ref.read(homeProvider.notifier).refresh(),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 28.w,
                        vertical: 12.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white : Colors.black,
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Text(
                        'Refresh',
                        style: TextStyle(
                          color: isDark ? Colors.black : Colors.white,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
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

class _AntigravityMediaPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;

  const _AntigravityMediaPill({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final bgColor = isActive
        ? (isDark ? Colors.white : Colors.black)
        : (isDark
              ? Colors.white.withValues(alpha: 0.065)
              : Colors.white.withValues(alpha: 0.9));
    final fgColor = isActive
        ? (isDark ? Colors.black : Colors.white)
        : (isDark ? Colors.white60 : Colors.black54);
    final borderColor = isActive
        ? Colors.transparent
        : (isDark
              ? Colors.white.withValues(alpha: 0.13)
              : Colors.black.withValues(alpha: 0.09));

    return AntigravityPressable(
      enableHaptics: true,
      pressedScale: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 9.h),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: borderColor, width: 1.0),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: (isDark ? Colors.white : Colors.black).withValues(
                      alpha: 0.16,
                    ),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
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
                fontSize: 12.5.sp,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
