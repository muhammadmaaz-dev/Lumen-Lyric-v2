import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/widgets/playlist_dialog.dart';
import 'package:musicapp/widgets/video_thumbnail.dart';
import 'package:share_plus/share_plus.dart';

class VideoOptionsSheet extends ConsumerWidget {
  final LocalVideoModel video;
  final VoidCallback? onPlay;

  const VideoOptionsSheet({
    super.key,
    required this.video,
    this.onPlay,
  });

  static Future<void> show(
    BuildContext context, {
    required LocalVideoModel video,
    VoidCallback? onPlay,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VideoOptionsSheet(video: video, onPlay: onPlay),
    );
  }

  Future<void> _shareMedia(BuildContext context) async {
    Navigator.pop(context);
    try {
      final file = await video.getFile();
      if (file == null || !await file.exists()) {
        Fluttertoast.showToast(
          msg: video.isPhoto
              ? 'Photo file not accessible'
              : 'Video file not accessible',
        );
        return;
      }
      await Share.shareXFiles([XFile(file.path)], text: video.title);
    } catch (_) {
      Fluttertoast.showToast(
        msg: video.isPhoto ? 'Could not share photo' : 'Could not share video',
      );
    }
  }

  Future<void> _showDetailsDialog(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final file = await video.getFile();
    int? fileSizeBytes;
    if (file != null && await file.exists()) {
      try {
        fileSizeBytes = await file.length();
      } catch (_) {}
    }

    if (!context.mounted) return;
    Navigator.pop(context);

    final bgColor = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final subColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(20.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                video.isPhoto ? 'Photo Details' : 'Video Details',
                style: TextStyle(
                  color: textColor,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16.h),
              _detailRow('Title', video.title, textColor, subColor),
              _detailRow(
                'Type',
                video.isPhoto ? 'Photo' : 'Video',
                textColor,
                subColor,
              ),
              _detailRow('Folder', video.folderName, textColor, subColor),
              if (video.isVideo && video.durationMs > 0)
                _detailRow(
                  'Duration',
                  video.formattedDuration,
                  textColor,
                  subColor,
                ),
              if (video.width > 0 && video.height > 0)
                _detailRow(
                  'Resolution',
                  '${video.width} × ${video.height}${video.isVideo && video.resolutionLabel.isNotEmpty ? ' (${video.resolutionLabel})' : ''}',
                  textColor,
                  subColor,
                ),
              if (fileSizeBytes != null)
                _detailRow(
                  'Size',
                  _formatFileSize(fileSizeBytes),
                  textColor,
                  subColor,
                ),
              _detailRow(
                'Modified',
                _formatDate(video.dateModified),
                textColor,
                subColor,
              ),
              if (file != null)
                _detailRow('Location', file.path, textColor, subColor),
              SizedBox(height: 12.h),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    'Close',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value,
    Color textColor,
    Color subColor,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: subColor,
              fontSize: 11.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            style: TextStyle(
              color: textColor,
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes >= 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    }
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark
        ? const Color(0xFF141414).withValues(alpha: 0.86)
        : Colors.white.withValues(alpha: 0.92);
    final actionBoxBg = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.055);
    final textColor = isDark ? Colors.white : Colors.black;
    final subColor = isDark ? Colors.white60 : Colors.black54;
    final dividerColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.black.withValues(alpha: 0.08);

    final subtitle = video.isPhoto
        ? '${video.folderName} • Photo'
        : '${video.folderName} • ${video.formattedDuration}';

    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
            border: Border(
              top: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.black.withValues(alpha: 0.08),
                width: 1,
              ),
            ),
          ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle
            Container(
              width: 36.w,
              height: 4.h,
              margin: EdgeInsets.only(bottom: 18.h),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[600] : Colors.grey[400],
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),

            // Header Row
            Row(
              children: [
                VideoThumbnailWidget(
                  video: video,
                  width: video.isPhoto ? 52.w : 72.w,
                  height: 48.h,
                  borderRadius: 6.r,
                  showDurationBadge: false,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        subtitle,
                        style: TextStyle(color: subColor, fontSize: 12.sp),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: 18.h),
            Divider(color: dividerColor, thickness: 1),
            SizedBox(height: 14.h),

            // Action Boxes Row (Play/View & Add to Playlist)
            Row(
              children: [
                if (onPlay != null) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        onPlay?.call();
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        decoration: BoxDecoration(
                          color: actionBoxBg,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              video.isPhoto
                                  ? Icons.fullscreen_rounded
                                  : Icons.play_arrow_rounded,
                              color: textColor,
                              size: 26.sp,
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              video.isPhoto ? 'View' : 'Play',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                ],
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      PlaylistSelectorDialog.showForVideo(context, video.id);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 14.h),
                      decoration: BoxDecoration(
                        color: actionBoxBg,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.playlist_add_rounded,
                            color: textColor,
                            size: 26.sp,
                          ),
                          SizedBox(height: 6.h),
                          Text(
                            'Add to playlist',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 14.h),
            Divider(color: dividerColor, thickness: 1),

            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.share_outlined, color: textColor, size: 22.sp),
              title: Text(
                'Share',
                style: TextStyle(
                  color: textColor,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
              onTap: () => _shareMedia(context),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.info_outline, color: textColor, size: 22.sp),
              title: Text(
                'Details',
                style: TextStyle(
                  color: textColor,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
              onTap: () => _showDetailsDialog(context),
            ),
            SizedBox(height: 6.h),
          ],
        ),
      ),
        ),
      ),
    );
  }
}
