import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/models/local_song_model.dart';
import 'package:musicapp/widgets/playlist_dialog.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:share_plus/share_plus.dart';

class SongOptionsWidget extends ConsumerWidget {
  final int songId;
  final String title;
  final String artist;
  final String filePath;
  final String? imageUrl;

  const SongOptionsWidget({
    super.key,
    required this.songId,
    required this.title,
    required this.artist,
    required this.filePath,
    this.imageUrl,
  });

  void _showRenameDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final textController = TextEditingController(text: title);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: bgColor,
          title: Text('Rename Song', style: TextStyle(color: textColor)),
          content: TextField(
            controller: textController,
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              hintText: 'Enter new title',
              hintStyle: const TextStyle(color: Colors.grey),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: textColor),
              ),
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? Colors.white : Colors.black,
                foregroundColor: isDark ? Colors.black : Colors.white,
                elevation: 0,
              ),
              onPressed: () {
                final newTitle = textController.text.trim();
                if (newTitle.isNotEmpty) {
                  AudioController.instance.renameSong(songId, newTitle);
                  Navigator.pop(dialogContext);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _shareAudio(BuildContext context) async {
    Navigator.pop(context);
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await Share.shareXFiles([XFile(file.path)], text: '$title - $artist');
      } else {
        Fluttertoast.showToast(msg: 'Audio file not accessible');
      }
    } catch (_) {
      Fluttertoast.showToast(msg: 'Could not share audio file');
    }
  }

  void _showDetailsDialog(BuildContext context, LocalSongModel song) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Navigator.pop(context);

    final bgColor = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final subColor = isDark ? Colors.grey[400]! : Colors.grey[600]!;

    final duration = Duration(milliseconds: song.duration);
    final formattedDuration =
        '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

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
                'Audio Details',
                style: TextStyle(
                  color: textColor,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16.h),
              _detailRow('Title', song.title, textColor, subColor),
              _detailRow('Artist', song.artist, textColor, subColor),
              if (song.albumArt.isNotEmpty)
                _detailRow('Album', song.albumArt, textColor, subColor),
              _detailRow('Duration', formattedDuration, textColor, subColor),
              _detailRow('Location', song.uri, textColor, subColor),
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

    return ValueListenableBuilder<List<LocalSongModel>>(
      valueListenable: AudioController.instance.songs,
      builder: (context, songs, child) {
        final song = songs.firstWhere(
          (element) => element.id == songId,
          orElse: () => LocalSongModel(
            id: songId,
            title: title,
            artist: artist,
            uri: filePath,
            albumArt: '',
            duration: 0,
            isLiked: false,
            artworkUrl: imageUrl,
          ),
        );

        final isLiked = song.isLiked;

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
                  width: 35.w,
                  height: 4.h,
                  margin: EdgeInsets.only(bottom: 18.h),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[600] : Colors.grey[400],
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),

                Row(
                  children: [
                    Container(
                      width: 44.w,
                      height: 44.h,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.grey[800] : Colors.grey[200],
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6.r),
                        child: _buildLocalArtwork(textColor),
                      ),
                    ),
                    SizedBox(width: 13.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            artist == '<unknown>' ? 'Unknown Artist' : artist,
                            style: TextStyle(color: subColor, fontSize: 11.sp),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        AudioController.instance.toggleLike(songId);
                      },
                      icon: Icon(
                        isLiked ? Icons.favorite : Icons.favorite_border,
                        color: isLiked ? Colors.red : textColor,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 18.h),
                Divider(color: dividerColor, thickness: 1),
                SizedBox(height: 14.h),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionBox(
                      Icons.edit_outlined,
                      'Rename',
                      actionBoxBg: actionBoxBg,
                      textColor: textColor,
                      onTap: () => _showRenameDialog(context),
                    ),
                    SizedBox(width: 10.w),
                    _buildActionBox(
                      Icons.playlist_add_rounded,
                      'Add to playlist',
                      actionBoxBg: actionBoxBg,
                      textColor: textColor,
                      onTap: () {
                        Navigator.pop(context);
                        PlaylistSelectorDialog.show(context, songId);
                      },
                    ),
                  ],
                ),

                SizedBox(height: 14.h),
                Divider(color: dividerColor, thickness: 1),

                _buildListTile(
                  Icons.share_outlined,
                  'Share',
                  iconColor: textColor,
                  textColor: textColor,
                  onTap: () => _shareAudio(context),
                ),
                _buildListTile(
                  Icons.info_outline,
                  'Details',
                  iconColor: textColor,
                  textColor: textColor,
                  onTap: () => _showDetailsDialog(context, song),
                ),
                _buildListTile(
                  Icons.visibility_off_outlined,
                  'Hide from library',
                  textColor: const Color(0xFFD85D5D),
                  iconColor: const Color(0xFFD85D5D),
                  onTap: () {
                    AudioController.instance.hideSongFromLibrary(songId);
                    Navigator.pop(context);
                    Fluttertoast.showToast(msg: 'Hidden from library');
                  },
                ),

                SizedBox(height: 6.h),
              ],
            ),
          ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLocalArtwork(Color iconColor) {
    return QueryArtworkWidget(
      id: songId,
      type: ArtworkType.AUDIO,
      nullArtworkWidget: Icon(Icons.music_note, color: iconColor),
    );
  }

  Widget _buildActionBox(
    IconData icon,
    String label, {
    required Color actionBoxBg,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 14.h),
          decoration: BoxDecoration(
            color: actionBoxBg,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Column(
            children: [
              Icon(icon, color: textColor, size: 24.sp),
              SizedBox(height: 6.h),
              Text(
                label,
                style: TextStyle(color: textColor, fontSize: 12.sp),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListTile(
    IconData icon,
    String title, {
    required Color iconColor,
    required Color textColor,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: iconColor, size: 22.sp),
      title: Text(
        title,
        style: TextStyle(
          color: textColor,
          fontSize: 15.sp,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}
