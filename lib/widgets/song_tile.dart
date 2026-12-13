import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/widgets/antigravity/antigravity_widgets.dart';
import 'package:on_audio_query/on_audio_query.dart';

class SongTile extends StatelessWidget {
  final String title;
  final String artist;
  final int duration;
  final int? songId;
  final String? imageUrl;
  final VoidCallback? onTap;
  final VoidCallback? onMenuTap;
  final List<PopupMenuEntry<String>>? menuItems;
  final void Function(String)? onMenuItemSelected;
  final bool isDarkTheme;
  final bool isPlaying;

  const SongTile({
    super.key,
    required this.title,
    required this.artist,
    required this.duration,
    this.songId,
    this.imageUrl,
    this.onTap,
    this.onMenuTap,
    this.menuItems,
    this.onMenuItemSelected,
    required this.isDarkTheme,
    this.isPlaying = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final secondaryTextColor = isDarkTheme ? Colors.white54 : Colors.black54;

    final cardFill = isPlaying
        ? (isDarkTheme
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.black.withValues(alpha: 0.08))
        : (isDarkTheme
              ? Colors.white.withValues(alpha: 0.045)
              : Colors.white.withValues(alpha: 0.85));

    final cardBorder = isPlaying
        ? (isDarkTheme
              ? Colors.white.withValues(alpha: 0.28)
              : Colors.black.withValues(alpha: 0.22))
        : (isDarkTheme
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05));

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: AntigravityPressable(
        pressedScale: 0.975,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: cardFill,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: cardBorder, width: 1.0),
            boxShadow: isPlaying
                ? [
                    BoxShadow(
                      color: isDarkTheme
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.07),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              // Floating Album Artwork with Active Equalizer Badge
              Stack(
                children: [
                  Container(
                    width: 48.w,
                    height: 48.w,
                    decoration: BoxDecoration(
                      color: isDarkTheme
                          ? Colors.white.withValues(alpha: 0.07)
                          : Colors.black.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: isDarkTheme
                            ? Colors.white.withValues(alpha: 0.10)
                            : Colors.black.withValues(alpha: 0.06),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11.r),
                      child: _buildArtwork(
                        isPlaying ? textColor : secondaryTextColor,
                      ),
                    ),
                  ),
                  if (isPlaying)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.48),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.graphic_eq_rounded,
                          color: Colors.white,
                          size: 22.sp,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(width: 12.w),

              // Title and Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14.sp,
                        fontWeight: isPlaying
                            ? FontWeight.w900
                            : FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      '$artist • ${_formatDuration(duration)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isPlaying
                            ? textColor.withValues(alpha: 0.8)
                            : secondaryTextColor,
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              _buildMenuButton(textColor.withValues(alpha: 0.7)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuButton(Color iconColor) {
    if (menuItems != null && menuItems!.isNotEmpty) {
      return PopupMenuButton<String>(
        icon: Icon(Icons.more_vert_rounded, color: iconColor, size: 20.sp),
        onSelected: onMenuItemSelected,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        color: isDarkTheme ? const Color(0xFF1A1A1A) : Colors.white,
        itemBuilder: (context) => menuItems!,
      );
    }

    return IconButton(
      visualDensity: VisualDensity.compact,
      onPressed: onMenuTap,
      icon: Icon(Icons.more_vert_rounded, color: iconColor, size: 20.sp),
    );
  }

  Widget _buildArtwork(Color? placeholderColor) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      final file = File(imageUrl!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildLocalArtwork(placeholderColor),
        );
      }
    }
    return _buildLocalArtwork(placeholderColor);
  }

  Widget _buildLocalArtwork(Color? placeholderColor) {
    if (songId != null) {
      return QueryArtworkWidget(
        keepOldArtwork: true,
        id: songId!,
        type: ArtworkType.AUDIO,
        nullArtworkWidget: Icon(
          Icons.music_note_rounded,
          color: placeholderColor,
          size: 24.sp,
        ),
      );
    }
    return Icon(
      Icons.music_note_rounded,
      color: placeholderColor,
      size: 24.sp,
    );
  }
}

String _formatDuration(int milliseconds) {
  final duration = Duration(milliseconds: milliseconds);
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
