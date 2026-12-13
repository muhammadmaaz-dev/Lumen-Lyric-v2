import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:musicapp/provider/audio_provider.dart';
import 'package:musicapp/provider/theme_provider.dart';
import 'package:musicapp/widgets/antigravity/antigravity_widgets.dart';

class FullPlayer extends ConsumerStatefulWidget {
  const FullPlayer({super.key});

  @override
  ConsumerState<FullPlayer> createState() => _FullPlayerState();
}

class _FullPlayerState extends ConsumerState<FullPlayer>
    with SingleTickerProviderStateMixin {
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  late final AnimationController _snapBackController;
  Animation<double>? _snapBackAnim;

  bool isExpanded = false;
  late bool _showLottie;
  double _dragOffset = 0.0;
  double _minSheetFraction = 0.1;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _showLottie = prefs.getBool('show_lottie_convert') ?? false;

    _snapBackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(() {
        if (_snapBackAnim != null && mounted) {
          setState(() => _dragOffset = _snapBackAnim!.value);
        }
      });

    _sheetController.addListener(() {
      if (!_sheetController.isAttached) return;
      final threshold = _minSheetFraction + 0.12;
      if (_sheetController.size > threshold && !isExpanded) {
        setState(() => isExpanded = true);
      } else if (_sheetController.size <= threshold && isExpanded) {
        setState(() => isExpanded = false);
      }
    });
  }

  @override
  void dispose() {
    _snapBackController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  void toggleSheet() {
    if (!_sheetController.isAttached) return;
    if (isExpanded) {
      _sheetController.animateTo(
        _minSheetFraction,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _sheetController.animateTo(
        0.76,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _minimizePlayer() {
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    if (isExpanded) return;
    _snapBackController.stop();
    final next = (_dragOffset + details.delta.dy).clamp(0.0, 420.0);
    if (next != _dragOffset) {
      setState(() => _dragOffset = next);
    }
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    if (isExpanded) return;
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffset > 105 || velocity > 620) {
      _minimizePlayer();
      return;
    }

    if (_dragOffset > 0) {
      _snapBackAnim = Tween<double>(begin: _dragOffset, end: 0.0).animate(
        CurvedAnimation(
          parent: _snapBackController,
          curve: Curves.easeOutCubic,
        ),
      );
      _snapBackController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AudioController.instance;
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    // Unified surface across status bar, header, and body (zero two-tone seam)
    final backgroundColor = isDarkTheme
        ? const Color(0xFF000000)
        : const Color(0xFFF3F4F6);
    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final subTextColor = isDarkTheme ? Colors.grey[400] : Colors.grey[600];
    final iconColor = isDarkTheme ? Colors.white : Colors.black;
    final playpause = isDarkTheme ? Colors.white : Colors.black;
    final playpauseicon = isDarkTheme ? Colors.black : Colors.white;
    final containerColor = isDarkTheme
        ? const Color.fromARGB(225, 0, 0, 0)
        : const Color.fromARGB(226, 255, 255, 255);
    final heartBgColor = isDarkTheme ? const Color(0xFF1A1A1A) : Colors.white;

    final overlayStyle = isDarkTheme
        ? const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Color(0xFF000000),
            systemNavigationBarIconBrightness: Brightness.light,
          )
        : const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: Color(0xFFF3F4F6),
            systemNavigationBarIconBrightness: Brightness.dark,
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: ValueListenableBuilder<int>(
        valueListenable: controller.currentIndex,
        builder: (context, index, _) {
          final song = controller.currentsong;
          if (song == null) {
            return Scaffold(backgroundColor: backgroundColor);
          }

          return Transform.translate(
            offset: Offset(0, _dragOffset),
            child: Scaffold(
              backgroundColor: backgroundColor,
              body: AntigravityBackdrop(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final availableHeight = math.max(
                      constraints.maxHeight,
                      320.0,
                    );
                    final bottomInset = MediaQuery.paddingOf(context).bottom;
                    final collapsedSheetHeight =
                        math.max(102.0, 104.h) + bottomInset;
                    final minSheetFraction =
                        (collapsedSheetHeight / availableHeight).clamp(
                          0.13,
                          0.28,
                        );
                    _minSheetFraction = minSheetFraction;

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        // Main Player Content (unified background + drag-to-collapse)
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onVerticalDragUpdate: _handleVerticalDragUpdate,
                          onVerticalDragEnd: _handleVerticalDragEnd,
                          child: SafeArea(
                            bottom: false,
                            child: Column(
                              children: [
                                // Unified Transparent "Now Playing" Header
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16.w,
                                    6.h,
                                    16.w,
                                    4.h,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      AntigravityPressable(
                                        enableHaptics: true,
                                        pressedScale: 0.9,
                                        onTap: _minimizePlayer,
                                        child: GlassSurface(
                                          width: 40.w,
                                          height: 40.w,
                                          borderRadius: 20.r,
                                          elevated: false,
                                          child: Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: iconColor,
                                            size: 26.sp,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        'Now Playing',
                                        style: TextStyle(
                                          color: textColor,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.3,
                                          fontSize: 19.sp,
                                        ),
                                      ),
                                      AntigravityPressable(
                                        enableHaptics: true,
                                        pressedScale: 0.9,
                                        onTap: () async {
                                          final newValue = !_showLottie;
                                          setState(() {
                                            _showLottie = newValue;
                                          });
                                          final prefs = ref.read(
                                            sharedPreferencesProvider,
                                          );
                                          await prefs.setBool(
                                            'show_lottie_convert',
                                            newValue,
                                          );
                                        },
                                        child: GlassSurface(
                                          width: 40.w,
                                          height: 40.w,
                                          borderRadius: 20.r,
                                          elevated: false,
                                          child: Icon(
                                            Icons.change_circle_outlined,
                                            color: textColor,
                                            size: 21.sp,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Responsive Artwork / Lottie Area (never overflows)
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, artConstraints) {
                                      final maxSide = math.min(
                                        artConstraints.maxWidth - 52.w,
                                        artConstraints.maxHeight - 36.h,
                                      );
                                      final artSize = maxSide
                                          .clamp(92.0, 246.w)
                                          .toDouble();

                                      return Center(
                                        child: AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 420,
                                          ),
                                          switchInCurve: Curves.easeOutCubic,
                                          switchOutCurve: Curves.easeOut,
                                          transitionBuilder:
                                              (
                                                Widget child,
                                                Animation<double> animation,
                                              ) {
                                                return ScaleTransition(
                                                  scale: Tween<double>(
                                                    begin: 0.94,
                                                    end: 1.0,
                                                  ).animate(animation),
                                                  child: FadeTransition(
                                                    opacity: animation,
                                                    child: child,
                                                  ),
                                                );
                                              },
                                          child: _showLottie
                                              ? SizedBox(
                                                  key: const ValueKey(
                                                    'lottie_view',
                                                  ),
                                                  width: artSize,
                                                  height: artSize,
                                                  child:
                                                      ValueListenableBuilder<
                                                        bool
                                                      >(
                                                        valueListenable:
                                                            controller
                                                                .isPlaying,
                                                        builder:
                                                            (
                                                              context,
                                                              isPlaying,
                                                              _,
                                                            ) {
                                                              return Lottie.asset(
                                                                isDarkTheme
                                                                    ? 'assets/animation/Astornaut-White.json'
                                                                    : 'assets/animation/Astornaut-Music.json',
                                                                fit: BoxFit
                                                                    .contain,
                                                                animate:
                                                                    isPlaying,
                                                              );
                                                            },
                                                      ),
                                                )
                                              : Padding(
                                                  key: const ValueKey(
                                                    'artwork_view',
                                                  ),
                                                  padding: EdgeInsets.only(
                                                    bottom: 14.h,
                                                  ),
                                                  child: AlbumArtWidget(
                                                    key: ValueKey(song.id),
                                                    songId: song.id,
                                                    artworkUrl: song.artworkUrl,
                                                    isDarkTheme: isDarkTheme,
                                                    heartBgColor: heartBgColor,
                                                    size: artSize,
                                                  ),
                                                ),
                                        ),
                                      );
                                    },
                                  ),
                                ),

                                SizedBox(height: 6.h),

                                // Flexible Song Title & Artist (intrinsic height, maxLines: 2)
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 24.w,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        song.title,
                                        style: TextStyle(
                                          fontSize: 20.sp,
                                          fontWeight: FontWeight.bold,
                                          height: 1.25,
                                          color: textColor,
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 4.h),
                                      Text(
                                        song.artist.isEmpty
                                            ? 'Unknown Artist'
                                            : song.artist,
                                        style: TextStyle(
                                          fontSize: 14.5.sp,
                                          color: subTextColor,
                                        ),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),

                                SizedBox(height: 14.h),

                                // Scrubber & Timestamps
                                Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 22.w,
                                  ),
                                  child: const PlayerProgressBar(),
                                ),

                                SizedBox(height: 14.h),

                                // Playback Transport Controls
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AntigravityPressable(
                                      enableHaptics: true,
                                      pressedScale: 0.9,
                                      onTap: controller.previousSong,
                                      child: GlassSurface(
                                        width: 50.w,
                                        height: 50.w,
                                        borderRadius: 25.r,
                                        elevated: false,
                                        child: Icon(
                                          Icons.skip_previous_rounded,
                                          size: 28.sp,
                                          color: iconColor,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 22.w),
                                    ValueListenableBuilder<bool>(
                                      valueListenable: controller.isPlaying,
                                      builder: (context, isPlaying, child) {
                                        return AntigravityPressable(
                                          enableHaptics: true,
                                          pressedScale: 0.92,
                                          onTap: controller.tooglePlayPause,
                                          child: Container(
                                            width: 66.w,
                                            height: 66.w,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: playpause,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: playpause.withValues(
                                                    alpha: 0.24,
                                                  ),
                                                  blurRadius: 22,
                                                  offset: const Offset(0, 6),
                                                ),
                                              ],
                                            ),
                                            child: Icon(
                                              isPlaying
                                                  ? Icons.pause_rounded
                                                  : Icons.play_arrow_rounded,
                                              color: playpauseicon,
                                              size: 34.sp,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    SizedBox(width: 22.w),
                                    AntigravityPressable(
                                      enableHaptics: true,
                                      pressedScale: 0.9,
                                      onTap: controller.nextSong,
                                      child: GlassSurface(
                                        width: 50.w,
                                        height: 50.w,
                                        borderRadius: 25.r,
                                        elevated: false,
                                        child: Icon(
                                          Icons.skip_next_rounded,
                                          size: 28.sp,
                                          color: iconColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                SizedBox(height: collapsedSheetHeight + 22.h),
                              ],
                            ),
                          ),
                        ),

                        // Draggable Lyrics Sheet (same design & drag behavior as original, overflow-safe)
                        DraggableScrollableSheet(
                          controller: _sheetController,
                          initialChildSize: minSheetFraction,
                          minChildSize: minSheetFraction,
                          maxChildSize: 0.85,
                          builder:
                              (
                                BuildContext context,
                                ScrollController scrollController,
                              ) {
                                return ClipRRect(
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(26.r),
                                  ),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 10.0,
                                      sigmaY: 10.0,
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: containerColor.withValues(
                                          alpha: 0.6,
                                        ),
                                        borderRadius: BorderRadius.vertical(
                                          top: Radius.circular(26.r),
                                        ),
                                        border: Border(
                                          top: BorderSide(
                                            color: isDarkTheme
                                                ? Colors.white.withValues(
                                                    alpha: 0.2,
                                                  )
                                                : Colors.black.withValues(
                                                    alpha: 0.2,
                                                  ),
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                      child: Column(
                                        children: [
                                          Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 21.w,
                                              vertical: 11.h,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Row(
                                                  children: [
                                                    Icon(
                                                      Icons.music_note_outlined,
                                                      color: subTextColor,
                                                      size: 24.sp,
                                                    ),
                                                    SizedBox(width: 9.w),
                                                    Text(
                                                      'Lyrics',
                                                      style: TextStyle(
                                                        fontSize: 17.sp,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: textColor,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                IconButton(
                                                  padding: EdgeInsets.zero,
                                                  constraints:
                                                      const BoxConstraints(),
                                                  style: IconButton.styleFrom(
                                                    tapTargetSize:
                                                        MaterialTapTargetSize
                                                            .shrinkWrap,
                                                  ),
                                                  icon: Container(
                                                    padding: EdgeInsets.all(
                                                      4.r,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: isDarkTheme
                                                          ? Colors.white
                                                                .withValues(
                                                                  alpha: 0.1,
                                                                )
                                                          : Colors.black
                                                                .withValues(
                                                                  alpha: 0.1,
                                                                ),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Icon(
                                                      isExpanded
                                                          ? Icons
                                                                .keyboard_arrow_down
                                                          : Icons
                                                                .keyboard_arrow_up,
                                                      color: textColor,
                                                      size: 28,
                                                    ),
                                                  ),
                                                  onPressed: toggleSheet,
                                                ),
                                              ],
                                            ),
                                          ),

                                          Expanded(
                                            child:
                                                ValueListenableBuilder<String?>(
                                                  valueListenable:
                                                      AudioController
                                                          .instance
                                                          .currentLrcContent,
                                                  builder: (context, lrcContent, child) {
                                                    final isSynced =
                                                        lrcContent != null &&
                                                        lrcContent.contains(
                                                          RegExp(
                                                            r'\[\d{2}:\d{2}',
                                                          ),
                                                        );

                                                    if (isSynced) {
                                                      return SyncedLyricsWidget(
                                                        key: ValueKey(
                                                          'synced_lyrics_${lrcContent.hashCode}',
                                                        ),
                                                        lrcContent: lrcContent,
                                                        scrollController:
                                                            scrollController,
                                                        highlightColor:
                                                            isDarkTheme
                                                            ? Colors.white
                                                            : const Color.fromARGB(
                                                                255,
                                                                0,
                                                                0,
                                                                0,
                                                              ),
                                                        defaultColor:
                                                            subTextColor ??
                                                            Colors.grey,
                                                        textColor: textColor,
                                                        isDarkTheme:
                                                            isDarkTheme,
                                                      );
                                                    } else {
                                                      return ValueListenableBuilder<
                                                        String
                                                      >(
                                                        valueListenable:
                                                            AudioController
                                                                .instance
                                                                .currentLyrics,
                                                        builder: (context, plainLyrics, _) {
                                                          final rawText =
                                                              lrcContent ??
                                                              plainLyrics;
                                                          final textToShow =
                                                              rawText
                                                                  .trim()
                                                                  .isEmpty
                                                              ? 'No Lyrics Available'
                                                              : rawText;

                                                          return SingleChildScrollView(
                                                            controller:
                                                                scrollController,
                                                            physics:
                                                                const BouncingScrollPhysics(),
                                                            padding:
                                                                EdgeInsets.fromLTRB(
                                                                  20.r,
                                                                  2.h,
                                                                  20.r,
                                                                  24.r +
                                                                      bottomInset,
                                                                ),
                                                            child: Text(
                                                              textToShow,
                                                              style: TextStyle(
                                                                fontSize: 16.sp,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontFamily:
                                                                    'Metropolis',
                                                                height: 1.45,
                                                                color:
                                                                    textColor,
                                                              ),
                                                              textAlign:
                                                                  TextAlign
                                                                      .center,
                                                            ),
                                                          );
                                                        },
                                                      );
                                                    }
                                                  },
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class AlbumArtWidget extends StatefulWidget {
  final int songId;
  final String? artworkUrl;
  final bool isDarkTheme;
  final Color heartBgColor;
  final double size;

  const AlbumArtWidget({
    super.key,
    required this.songId,
    this.artworkUrl,
    required this.isDarkTheme,
    required this.heartBgColor,
    required this.size,
  });

  @override
  State<AlbumArtWidget> createState() => _AlbumArtWidgetState();
}

class _AlbumArtWidgetState extends State<AlbumArtWidget> {
  @override
  Widget build(BuildContext context) {
    final placeholderColor = widget.isDarkTheme
        ? Colors.grey[800]
        : Colors.grey[300];
    final artSize = widget.size;

    return Center(
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: artSize,
            height: artSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28.r),
              color: placeholderColor,
              border: Border.all(
                color: widget.isDarkTheme
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.black.withValues(alpha: 0.08),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: widget.isDarkTheme ? 0.55 : 0.14,
                  ),
                  blurRadius: 32,
                  spreadRadius: -4,
                  offset: const Offset(0, 14),
                ),
                if (widget.isDarkTheme)
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.06),
                    blurRadius: 24,
                    offset: const Offset(0, -2),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(27.r),
              child: _buildArtworkImage(artSize),
            ),
          ),

          Positioned(
            bottom: -18.h,
            child: GestureDetector(
              onTap: () {
                AudioController.instance.toggleLike(widget.songId);
              },
              child: Container(
                padding: EdgeInsets.all(10.r),
                decoration: BoxDecoration(
                  color: widget.heartBgColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ValueListenableBuilder<List<dynamic>>(
                  valueListenable: AudioController.instance.songs,
                  builder: (context, songs, _) {
                    final isLiked = songs.any(
                      (element) =>
                          element.id == widget.songId && element.isLiked,
                    );

                    return Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      color: isLiked ? Colors.red : Colors.grey,
                      size: 24.sp,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArtworkImage(double artSize) {
    if (widget.artworkUrl != null && widget.artworkUrl!.isNotEmpty) {
      final file = File(widget.artworkUrl!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _buildLocalArtwork(artSize);
          },
        );
      }
    }
    return _buildLocalArtwork(artSize);
  }

  Widget _buildLocalArtwork(double artSize) {
    return QueryArtworkWidget(
      id: widget.songId,
      type: ArtworkType.AUDIO,
      artworkHeight: artSize,
      artworkWidth: artSize,
      artworkFit: BoxFit.cover,
      keepOldArtwork: true,
      nullArtworkWidget: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28.r),
          gradient: const LinearGradient(
            colors: [Color(0xFF8E97FD), Color(0xFFC2E9FB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Icon(Icons.music_note, size: artSize * 0.28, color: Colors.white),
      ),
    );
  }
}

class PlayerProgressBar extends ConsumerStatefulWidget {
  const PlayerProgressBar({super.key});

  @override
  ConsumerState<PlayerProgressBar> createState() => _PlayerProgressBarState();
}

class _PlayerProgressBarState extends ConsumerState<PlayerProgressBar> {
  bool isDragging = false;
  double? dragValue;

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final subTextColor = isDarkTheme ? Colors.grey[400] : Colors.grey[600];
    final thumbColor = isDarkTheme ? Colors.black : Colors.white;
    final trackColors = isDarkTheme ? Colors.white : Colors.black;

    final progressAsync = ref.watch(progressProvider);

    return progressAsync.when(
      data: (progress) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 18.h,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: trackColors,
                  thumbColor: thumbColor,
                  trackHeight: 7.h,
                  thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8.5.r),
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: Slider(
                  value: isDragging ? dragValue ?? 0 : progress.safeValue,
                  max: progress.totalSeconds,
                  onChangeStart: (value) {
                    setState(() {
                      isDragging = true;
                      dragValue = value;
                    });
                  },
                  onChanged: (value) {
                    setState(() {
                      dragValue = value;
                    });
                  },
                  onChangeEnd: (value) {
                    AudioController.instance.audioPlayer.seek(
                      Duration(seconds: value.toInt()),
                    );
                    setState(() {
                      isDragging = false;
                      dragValue = null;
                    });
                  },
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _format(progress.current),
                  style: TextStyle(color: subTextColor, fontSize: 12.sp),
                ),
                Text(
                  _format(progress.total),
                  style: TextStyle(color: subTextColor, fontSize: 12.sp),
                ),
              ],
            ),
          ],
        );
      },
      loading: () => const SizedBox(height: 40),
      error: (err, stack) => const SizedBox(height: 40),
    );
  }

  String _format(Duration d) {
    if (d.isNegative) return '00:00';
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

/// Parsed LRC line: timestamp in ms + text
class _LrcLine {
  final int timeMs;
  final String text;
  const _LrcLine(this.timeMs, this.text);
}

/// Custom synced lyrics widget with real-time line highlighting & auto-scroll.
class SyncedLyricsWidget extends StatefulWidget {
  final String lrcContent;
  final ScrollController scrollController;
  final Color highlightColor;
  final Color defaultColor;
  final Color textColor;
  final bool isDarkTheme;

  const SyncedLyricsWidget({
    super.key,
    required this.lrcContent,
    required this.scrollController,
    required this.highlightColor,
    required this.defaultColor,
    required this.textColor,
    required this.isDarkTheme,
  });

  @override
  State<SyncedLyricsWidget> createState() => _SyncedLyricsWidgetState();
}

class _SyncedLyricsWidgetState extends State<SyncedLyricsWidget> {
  List<_LrcLine> _lines = [];
  int _currentLineIndex = -1;
  StreamSubscription<Duration>? _positionSub;

  bool _isUserScrolling = false;
  Timer? _resumeTimer;

  final Map<int, GlobalKey> _lineKeys = {};

  @override
  void initState() {
    super.initState();
    _lines = _parseLrc(widget.lrcContent);
    _initLineKeys();
    _startListening();
  }

  void _initLineKeys() {
    _lineKeys.clear();
    for (int i = 0; i < _lines.length; i++) {
      _lineKeys[i] = GlobalKey();
    }
  }

  void _startListening() {
    _positionSub?.cancel();
    _positionSub = AudioController.instance.audioPlayer.positionStream.listen(
      _onPositionChanged,
    );
  }

  @override
  void didUpdateWidget(covariant SyncedLyricsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lrcContent != widget.lrcContent) {
      setState(() {
        _lines = _parseLrc(widget.lrcContent);
        _currentLineIndex = -1;
        _initLineKeys();
      });
    }
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _resumeTimer?.cancel();
    super.dispose();
  }

  List<_LrcLine> _parseLrc(String lrc) {
    final regex = RegExp(r'\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]\s*(.*)');
    final List<_LrcLine> result = [];

    for (final line in lrc.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final match = regex.firstMatch(trimmed);
      if (match != null) {
        final min = int.tryParse(match.group(1) ?? '') ?? 0;
        final sec = int.tryParse(match.group(2) ?? '') ?? 0;
        final msStr = match.group(3);
        int ms = 0;
        if (msStr != null && msStr.isNotEmpty) {
          final msVal = int.tryParse(msStr) ?? 0;
          if (msStr.length == 1) {
            ms = msVal * 100;
          } else if (msStr.length == 2) {
            ms = msVal * 10;
          } else {
            ms = msVal;
          }
        }
        final totalMs = min * 60000 + sec * 1000 + ms;
        final text = match.group(4)?.trim() ?? '';
        if (text.isNotEmpty) {
          result.add(_LrcLine(totalMs, text));
        }
      }
    }
    result.sort((a, b) => a.timeMs.compareTo(b.timeMs));
    return result;
  }

  void _onPositionChanged(Duration position) {
    if (_lines.isEmpty || !mounted) return;

    final posMs = position.inMilliseconds;
    int newIndex = -1;

    for (int i = _lines.length - 1; i >= 0; i--) {
      if (posMs >= _lines[i].timeMs) {
        newIndex = i;
        break;
      }
    }

    if (newIndex != _currentLineIndex) {
      setState(() {
        _currentLineIndex = newIndex;
      });
      if (!_isUserScrolling) {
        _scrollToLine(newIndex);
      }
    }
  }

  void _scrollToLine(int index) {
    if (index < 0 || !_lineKeys.containsKey(index)) return;
    final key = _lineKeys[index];

    if (key?.currentContext == null) return;

    Scrollable.ensureVisible(
      key!.currentContext!,
      alignment: 0.35,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_lines.isEmpty) {
      return Center(
        child: Text(
          'No Lyrics Available',
          style: TextStyle(color: widget.textColor, fontSize: 18.sp),
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification) {
          if (notification.dragDetails != null) {
            _isUserScrolling = true;
            _resumeTimer?.cancel();
          }
        } else if (notification is ScrollEndNotification) {
          _resumeTimer = Timer(const Duration(seconds: 2), () {
            if (mounted) _isUserScrolling = false;
          });
        }
        return false;
      },
      child: ListView.builder(
        controller: widget.scrollController,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          top: 20.h,
          bottom: 100.h,
          left: 16.w,
          right: 16.w,
        ),
        itemCount: _lines.length,
        itemBuilder: (context, index) {
          final isActive = index == _currentLineIndex;
          final isPrevious = index == _currentLineIndex - 1;
          final isNext = index == _currentLineIndex + 1;

          double opacity;
          if (isActive) {
            opacity = 1.0;
          } else if (isPrevious || isNext) {
            opacity = 0.7;
          } else {
            opacity = 0.5;
          }

          return Container(
            key: _lineKeys[index],
            margin: EdgeInsets.symmetric(vertical: isActive ? 8.h : 4.h),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                vertical: isActive ? 14.h : 8.h,
                horizontal: 12.w,
              ),
              decoration: isActive
                  ? BoxDecoration(
                      color: widget.highlightColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12.r),
                    )
                  : null,
              child: AnimatedScale(
                scale: isActive ? 1.05 : 1.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: opacity,
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    _lines[index].text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isActive ? 22.sp : 16.sp,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                      fontFamily: 'Metropolis',
                      color: isActive
                          ? widget.highlightColor
                          : widget.defaultColor,
                      height: 1.5,
                      letterSpacing: isActive ? 0.5 : 0,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
