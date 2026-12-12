import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/pages/SettingScreen/liked_songs_screen.dart';
import 'package:musicapp/pages/SettingScreen/playlists.dart';
import 'package:musicapp/provider/home_provider.dart';
import 'package:musicapp/provider/profile_provider.dart';
import 'package:musicapp/provider/theme_provider.dart';
import 'package:musicapp/services/song_cache_service.dart';
import 'package:musicapp/services/storage_permission_service.dart';
import 'package:musicapp/utils/slide_route.dart';
import 'package:musicapp/widgets/setting_tile.dart';

class SettingScreen extends ConsumerWidget {
  const SettingScreen({super.key});

  Future<void> _showEditNameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final controller = TextEditingController(text: currentName);

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(22.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Edit Display Name',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 18.h),
              TextField(
                controller: controller,
                autofocus: true,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  hintText: 'Enter your name',
                  hintStyle: const TextStyle(color: Colors.grey),
                  filled: true,
                  fillColor: isDark ? Colors.grey[900] : Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 12.h,
                  ),
                ),
                onSubmitted: (val) => Navigator.pop(dialogContext, val.trim()),
              ),
              SizedBox(height: 20.h),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: TextButton.styleFrom(
                        backgroundColor: isDark
                            ? Colors.grey[800]
                            : Colors.grey[200],
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.pop(dialogContext, controller.text.trim()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? Colors.white : Colors.black,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Save',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString('user_name', newName);
      ref.read(userNameProvider.notifier).state = newName;
      Fluttertoast.showToast(msg: 'Profile name updated');
    }
  }

  Future<void> _rescanLocalMedia(WidgetRef ref) async {
    Fluttertoast.showToast(msg: 'Scanning local media...');
    await SongCacheService.instance.clearCache();
    ref.read(homeProvider.notifier).clearThumbnailCache();
    await Future.wait([
      ref.read(homeProvider.notifier).refresh(),
      AudioController.instance.loadSongs(requestPermission: true),
    ]);
    Fluttertoast.showToast(msg: 'Local media updated');
  }

  Future<void> _managePermissions(BuildContext context, WidgetRef ref) async {
    final service = StoragePermissionService.instance;
    final visualPerm = await service.checkVisualMediaPermissions();
    final audioPerm = await service.checkAudioPermission();

    if (visualPerm.hasVideoAccess &&
        visualPerm.hasPhotoAccess &&
        audioPerm == MediaPermissionState.granted) {
      Fluttertoast.showToast(msg: 'Videos, photos & audio permissions granted');
      return;
    }

    if (visualPerm.isPermanentlyDenied ||
        audioPerm == MediaPermissionState.permanentlyDenied) {
      await service.openSettings();
      return;
    }

    await service.requestAllMediaPermissions();
    await ref.read(homeProvider.notifier).refresh();
    await AudioController.instance.loadSongs(requestPermission: false);
  }

  void _showInfoDialog(
    BuildContext context, {
    required String title,
    required String body,
    bool showLogo = false,
    String? subtitle,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          padding: EdgeInsets.all(22.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showLogo) ...[
                Image.asset(
                  'assets/logo/logo.png',
                  width: 64.w,
                  height: 64.w,
                  fit: BoxFit.contain,
                ),
                SizedBox(height: 12.h),
              ],
              Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: 4.h),
                Text(
                  subtitle,
                  style: TextStyle(color: subColor, fontSize: 12.sp),
                ),
              ],
              SizedBox(height: 14.h),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: subColor,
                  fontSize: 13.sp,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 18.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? Colors.white : Colors.black,
                    foregroundColor: isDark ? Colors.black : Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileImage = ref.watch(profileImageProvider);
    final userName = ref.watch(userNameProvider);

    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDarkTheme
        ? const Color(0xff000000)
        : const Color(0xfff3f4f6);
    final cardColor = isDarkTheme
        ? const Color(0xff1a1a1a)
        : const Color(0xffffffff);
    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final avatarBgColor = isDarkTheme
        ? const Color(0xff3a3a3c)
        : const Color(0xffffffff);
    final dividerColor = isDarkTheme ? Colors.grey[800] : Colors.grey[300];

    return Scaffold(
      backgroundColor: backgroundColor,
      body: RepaintBoundary(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: backgroundColor,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                pinned: true,
                floating: true,
                expandedHeight: 70.h,
                flexibleSpace: Container(
                  color: backgroundColor,
                  child: FlexibleSpaceBar(
                    titlePadding: EdgeInsets.only(left: 18.w, bottom: 14.h),
                    title: Text(
                      'Settings',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 19.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(13.r),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 9.h),

                      // Profile Header
                      Center(
                        child: GestureDetector(
                          onTap: () =>
                              _showEditNameDialog(context, ref, userName),
                          child: Column(
                            children: [
                              Container(
                                width: 106.w,
                                height: 106.w,
                                decoration: BoxDecoration(
                                  color: avatarBgColor,
                                  shape: BoxShape.circle,
                                  image: DecorationImage(
                                    image: AssetImage(profileImage),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              SizedBox(height: 14.h),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    userName,
                                    style: TextStyle(
                                      fontSize: 21.sp,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  SizedBox(width: 6.w),
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 16.sp,
                                    color: textColor.withValues(alpha: 0.45),
                                  ),
                                ],
                              ),
                              SizedBox(height: 4.h),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: 26.h),

                      // Appearance
                      Text(
                        'Appearance',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 11.h),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: ListTile(
                          leading: Icon(Icons.dark_mode, color: textColor),
                          title: Text(
                            'Dark Theme',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w500,
                              color: textColor,
                            ),
                          ),
                          trailing: _DarkModeToggle(isDarkTheme: isDarkTheme),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),

                      SizedBox(height: 19.h),

                      // Library & Activity
                      Text(
                        'Library & Activity',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 11.h),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Column(
                          children: [
                            SettingsTile(
                              icon: Icons.favorite_border,
                              title: 'Liked Songs',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  SlideRightToLeftRoute(
                                    page: const LikedSongsScreen(),
                                  ),
                                );
                              },
                              isDarkTheme: isDarkTheme,
                              textColor: textColor,
                            ),
                            Divider(
                              height: 0.9.h,
                              color: dividerColor,
                              indent: 10,
                              endIndent: 10,
                            ),
                            SettingsTile(
                              icon: Icons.queue_music,
                              title: 'Playlists',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  SlideRightToLeftRoute(
                                    page: const PlaylistsScreen(),
                                  ),
                                );
                              },
                              isDarkTheme: isDarkTheme,
                              isLast: true,
                              textColor: textColor,
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 22.h),

                      // Privacy & Security
                      Text(
                        'Privacy & Security',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            SettingsTile(
                              icon: Icons.perm_media_outlined,
                              title: 'Media Permissions',
                              onTap: () => _managePermissions(context, ref),
                              isDarkTheme: isDarkTheme,
                              textColor: textColor,
                            ),
                            Divider(
                              height: 0.9.h,
                              color: dividerColor,
                              indent: 10,
                              endIndent: 10,
                            ),
                            SettingsTile(
                              icon: Icons.refresh_rounded,
                              title: 'Rescan Local Media',
                              onTap: () => _rescanLocalMedia(ref),
                              isDarkTheme: isDarkTheme,
                              isLast: true,
                              textColor: textColor,
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 22.h),

                      // Support
                      Text(
                        'Support',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Column(
                          children: [
                            SettingsTile(
                              icon: Icons.feedback_outlined,
                              title: 'Feedback',
                              onTap: () => _showInfoDialog(
                                context,
                                title: 'Feedback',
                                body:
                                    'Lumen Lyric runs 100% offline on your device with no tracking or accounts. Share suggestions or bug reports through the Play Store listing.',
                              ),
                              isDarkTheme: isDarkTheme,
                              textColor: textColor,
                            ),
                            Divider(
                              height: 0.9.h,
                              color: dividerColor,
                              indent: 10,
                              endIndent: 10,
                            ),
                            SettingsTile(
                              icon: Icons.info_outline,
                              title: 'About App',
                              onTap: () => _showInfoDialog(
                                context,
                                title: 'Lumen Lyric',
                                subtitle: 'Version 1.0.0',
                                showLogo: true,
                                body:
                                    'A minimalist offline player for your local device videos and audio. All media stays privately on your device.',
                              ),
                              isDarkTheme: isDarkTheme,
                              isLast: true,
                              textColor: textColor,
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 36.h),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DarkModeToggle extends ConsumerStatefulWidget {
  final bool isDarkTheme;

  const _DarkModeToggle({required this.isDarkTheme});

  @override
  ConsumerState<_DarkModeToggle> createState() => _DarkModeToggleState();
}

class _DarkModeToggleState extends ConsumerState<_DarkModeToggle> {
  late bool _localValue;

  @override
  void initState() {
    super.initState();
    _localValue = widget.isDarkTheme;
  }

  @override
  void didUpdateWidget(covariant _DarkModeToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDarkTheme != widget.isDarkTheme) {
      _localValue = widget.isDarkTheme;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Switch(
      value: _localValue,
      onChanged: (value) async {
        setState(() => _localValue = value);
        await Future.delayed(const Duration(milliseconds: 150));
        if (!mounted) return;
        final notifier = ref.read(themeModeProvider.notifier);
        notifier.state = value ? ThemeMode.dark : ThemeMode.light;
        saveThemeToPrefs(ref, notifier.state);
      },
    );
  }
}
