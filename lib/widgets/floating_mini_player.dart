import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/pages/full_player.dart';
import 'package:musicapp/utils/player_sheet_route.dart';
import 'package:on_audio_query/on_audio_query.dart';

/// Floating frosted-glass Mini Player with smooth AnimatedSlide + AnimatedOpacity
/// appearance/dismissal, clean diffused ambient shadow (no harsh bottom bar),
/// and smooth vertical slide-up transition into [FullPlayer].
class FloatingMiniPlayer extends StatefulWidget {
  final double horizontalPadding;

  const FloatingMiniPlayer({
    super.key,
    this.horizontalPadding = 14,
  });

  @override
  State<FloatingMiniPlayer> createState() => _FloatingMiniPlayerState();
}

class _FloatingMiniPlayerState extends State<FloatingMiniPlayer> {
  final AudioController _controller = AudioController.instance;
  LocalSongModel? _cachedSong;
  bool _isOpeningFullPlayer = false;

  Future<void> _openFullPlayer() async {
    if (_isOpeningFullPlayer || _controller.currentsong == null) return;
    _isOpeningFullPlayer = true;
    HapticFeedback.selectionClick();
    try {
      await Navigator.of(
        context,
        rootNavigator: true,
      ).push(PlayerSheetRoute<void>(page: const FullPlayer()));
    } finally {
      if (mounted) {
        _isOpeningFullPlayer = false;
      }
    }
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -240) {
      _openFullPlayer();
    } else if (velocity > 280) {
      HapticFeedback.lightImpact();
      _controller.closePlayer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return ValueListenableBuilder<int>(
      valueListenable: _controller.currentIndex,
      builder: (context, currentIndex, _) {
        final activeSong = _controller.currentsong;
        final isVisible = currentIndex != -1 && activeSong != null;
        if (activeSong != null) {
          _cachedSong = activeSong;
        }

        final displaySong = activeSong ?? _cachedSong;
        if (displaySong == null) {
          return const SizedBox.shrink();
        }

        return IgnorePointer(
          ignoring: !isVisible,
          child: AnimatedSlide(
            offset: isVisible ? Offset.zero : const Offset(0, 0.35),
            duration: animDuration,
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: isVisible ? 1.0 : 0.0,
              duration: animDuration,
              curve: Curves.easeOutCubic,
              child: _buildCard(
                song: displaySong,
                isDarkTheme: isDarkTheme,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard({
    required LocalSongModel song,
    required bool isDarkTheme,
  }) {
    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final subTextColor = isDarkTheme ? Colors.white60 : Colors.black54;
    final radius = BorderRadius.circular(20.r);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _openFullPlayer,
      onVerticalDragEnd: _handleVerticalDragEnd,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding.w),
        child: Container(
          height: 64.h,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: isDarkTheme
                    ? Colors.black.withValues(alpha: 0.36)
                    : Colors.black.withValues(alpha: 0.07),
                blurRadius: 18,
                spreadRadius: -2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDarkTheme
                        ? [
                            const Color(0xFF222222).withValues(alpha: 0.88),
                            const Color(0xFF121212).withValues(alpha: 0.92),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.95),
                            Colors.white.withValues(alpha: 0.86),
                          ],
                  ),
                  border: Border.all(
                    color: isDarkTheme
                        ? Colors.white.withValues(alpha: 0.13)
                        : Colors.black.withValues(alpha: 0.07),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    // Artwork thumbnail
                    Container(
                      width: 44.w,
                      height: 44.w,
                      decoration: BoxDecoration(
                        color: isDarkTheme
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: isDarkTheme
                              ? Colors.white.withValues(alpha: 0.12)
                              : Colors.black.withValues(alpha: 0.06),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11.r),
                        child: _buildArtwork(song, textColor),
                      ),
                    ),
                    SizedBox(width: 11.w),

                    // Title & Artist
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
                              color: textColor,
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            song.artist.isEmpty ? 'Unknown' : song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: subTextColor,
                              fontSize: 11.sp,
                            ),
                          ),
                        ],
                      ),
                    ),

                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.skip_previous_rounded,
                        color: textColor.withValues(alpha: 0.85),
                        size: 22.sp,
                      ),
                      onPressed: _controller.previousSong,
                    ),

                    ValueListenableBuilder<bool>(
                      valueListenable: _controller.isPlaying,
                      builder: (context, isPlaying, _) {
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            _controller.tooglePlayPause();
                          },
                          child: Container(
                            width: 36.w,
                            height: 36.w,
                            decoration: BoxDecoration(
                              color: textColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: isDarkTheme ? Colors.black : Colors.white,
                              size: 21.sp,
                            ),
                          ),
                        );
                      },
                    ),

                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.skip_next_rounded,
                        color: textColor.withValues(alpha: 0.85),
                        size: 22.sp,
                      ),
                      onPressed: _controller.nextSong,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArtwork(LocalSongModel song, Color iconColor) {
    if (song.artworkUrl != null && song.artworkUrl!.isNotEmpty) {
      final file = File(song.artworkUrl!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildDefaultArtwork(song, iconColor),
        );
      }
    }
    return _buildDefaultArtwork(song, iconColor);
  }

  Widget _buildDefaultArtwork(LocalSongModel song, Color iconColor) {
    return QueryArtworkWidget(
      id: song.id,
      type: ArtworkType.AUDIO,
      artworkHeight: 44.w,
      artworkWidth: 44.w,
      artworkFit: BoxFit.cover,
      nullArtworkWidget: Icon(
        Icons.music_note_rounded,
        color: iconColor,
        size: 22.sp,
      ),
    );
  }
}
