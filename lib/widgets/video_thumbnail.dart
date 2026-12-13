import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/provider/home_provider.dart';

class VideoThumbnailWidget extends ConsumerStatefulWidget {
  final LocalVideoModel video;
  final double? width;
  final double? height;
  final double borderRadius;
  final bool showDurationBadge;
  final bool showPlayIcon;
  final bool compactBadge;

  const VideoThumbnailWidget({
    super.key,
    required this.video,
    this.width,
    this.height,
    this.borderRadius = 8,
    this.showDurationBadge = true,
    this.showPlayIcon = false,
    this.compactBadge = false,
  });

  @override
  ConsumerState<VideoThumbnailWidget> createState() =>
      _VideoThumbnailWidgetState();
}

class _VideoThumbnailWidgetState extends ConsumerState<VideoThumbnailWidget> {
  Uint8List? _bytes;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant VideoThumbnailWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.video.id != widget.video.id) {
      _bytes = null;
      _loaded = false;
      _loadThumbnail();
    }
  }

  Future<void> _loadThumbnail() async {
    final notifier = ref.read(homeProvider.notifier);
    final cached = notifier.getCachedThumbnail(widget.video.id);
    if (cached != null) {
      if (mounted) {
        setState(() {
          _bytes = cached;
          _loaded = true;
        });
      }
      return;
    }

    final data = await notifier.loadThumbnail(
      widget.video,
      square: widget.compactBadge,
    );
    if (mounted) {
      setState(() {
        _bytes = data;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final placeholderBg = isDark
        ? const Color(0xFF141414)
        : const Color(0xFFE5E7EB);
    final iconColor = isDark ? Colors.white24 : Colors.black26;
    final isVideo = widget.video.isVideo;

    final isLandscape =
        widget.video.width > 0 &&
        widget.video.height > 0 &&
        widget.video.width >= widget.video.height;
    final int? targetCacheWidth = widget.compactBadge
        ? (isLandscape ? null : 300)
        : 360;
    final int? targetCacheHeight = widget.compactBadge
        ? (isLandscape ? 300 : null)
        : null;

    final content = SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: placeholderBg,
            child: _bytes != null
                ? Image.memory(
                    _bytes!,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    cacheWidth: targetCacheWidth,
                    cacheHeight: targetCacheHeight,
                    filterQuality: FilterQuality.medium,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => Center(
                      child: Icon(
                        isVideo
                            ? Icons.videocam_outlined
                            : Icons.image_outlined,
                        color: iconColor,
                        size: widget.compactBadge ? 20.sp : 24.sp,
                      ),
                    ),
                  )
                : Center(
                    child: Icon(
                      isVideo
                          ? (_loaded
                              ? Icons.videocam_outlined
                              : Icons.movie_creation_outlined)
                          : Icons.image_outlined,
                      color: iconColor,
                      size: widget.compactBadge ? 20.sp : 24.sp,
                    ),
                  ),
          ),

          if (widget.showPlayIcon && isVideo)
            Center(
              child: Container(
                padding: EdgeInsets.all(6.r),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 18.sp,
                ),
              ),
            ),

          if (widget.showDurationBadge &&
              isVideo &&
              widget.video.durationMs > 0)
            Positioned(
              right: widget.compactBadge ? 4.w : 6.w,
              bottom: widget.compactBadge ? 4.h : 5.h,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compactBadge ? 5.w : 6.5.w,
                  vertical: widget.compactBadge ? 2.h : 2.5.h,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(
                    widget.compactBadge ? 5.r : 6.r,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                    width: 0.6,
                  ),
                ),
                child: Text(
                  widget.video.formattedDuration,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.compactBadge ? 9.sp : 10.sp,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    letterSpacing: 0.15,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (widget.borderRadius <= 0) {
      return content;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: content,
    );
  }
}
