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
import 'package:musicapp/widgets/antigravity/antigravity_widgets.dart';
import 'package:musicapp/widgets/setting_tile.dart';

class SettingScreen extends ConsumerWidget {
  const SettingScreen({super.key});

  Future<void> _showEditNameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black;
    final controller = TextEditingController(text: currentName);

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassSurface(
          borderRadius: 24.r,
          enableBlur: true,
          blurSigma: 20,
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
                  fontWeight: FontWeight.w900,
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
                  fillColor: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14.r),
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
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.06),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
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
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Save',
                        style: TextStyle(fontWeight: FontWeight.w700),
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
    final textColor = isDark ? Colors.white : Colors.black;
    final subColor = isDark ? Colors.white60 : Colors.black54;

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassSurface(
          borderRadius: 24.r,
          enableBlur: true,
          blurSigma: 20,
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
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.w700),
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

    final textColor = isDarkTheme ? Colors.white : Colors.black;
    final subColor = isDarkTheme ? Colors.white60 : Colors.black54;
    final dividerColor = isDarkTheme
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.07);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AntigravityBackdrop(
        child: RepaintBoundary(
          child: SafeArea(
            bottom: false,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 0),
                    child: Text(
                      'Settings',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 27.sp,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 22.h),

                        // Spatial Floating Profile Hero
                        Center(
                          child: AntigravityPressable(
                            enableHaptics: true,
                            pressedScale: 0.96,
                            onTap: () =>
                                _showEditNameDialog(context, ref, userName),
                            child: Column(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(4.r),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDarkTheme
                                          ? Colors.white.withValues(alpha: 0.22)
                                          : Colors.black.withValues(alpha: 0.12),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: isDarkTheme
                                            ? Colors.white.withValues(
                                                alpha: 0.09,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.10,
                                              ),
                                        blurRadius: 32,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: Container(
                                    width: 100.w,
                                    height: 100.w,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      image: DecorationImage(
                                        image: AssetImage(profileImage),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 14.h),
                                Text(
                                  userName,
                                  style: TextStyle(
                                    fontSize: 22.sp,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.3,
                                    color: textColor,
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                GlassSurface(
                                  borderRadius: 16.r,
                                  elevated: false,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12.w,
                                    vertical: 5.h,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit_outlined,
                                        size: 13.sp,
                                        color: subColor,
                                      ),
                                      SizedBox(width: 5.w),
                                      Text(
                                        'Edit Profile',
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.w600,
                                          color: subColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        SizedBox(height: 28.h),

                        // Appearance
                        _buildSectionLabel('Appearance', subColor),
                        SizedBox(height: 10.h),
                        GlassSurface(
                          borderRadius: 18.r,
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 6.h,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34.w,
                                height: 34.w,
                                decoration: BoxDecoration(
                                  color: isDarkTheme
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : Colors.black.withValues(alpha: 0.055),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Icon(
                                  Icons.dark_mode_rounded,
                                  size: 19.sp,
                                  color: textColor,
                                ),
                              ),
                              SizedBox(width: 14.w),
                              Expanded(
                                child: Text(
                                  'Dark Theme',
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              _DarkModeToggle(isDarkTheme: isDarkTheme),
                            ],
                          ),
                        ),

                        SizedBox(height: 22.h),

                        // Library & Activity
                        _buildSectionLabel('Library & Activity', subColor),
                        SizedBox(height: 10.h),
                        GlassSurface(
                          borderRadius: 18.r,
                          child: Column(
                            children: [
                              SettingsTile(
                                icon: Icons.favorite_border_rounded,
                                title: 'Liked Songs',
                                onTap: () {
                                  Navigator.of(context, rootNavigator: true)
                                      .push(
                                        SlideRightToLeftRoute(
                                          page: const LikedSongsScreen(),
                                        ),
                                      );
                                },
                                isDarkTheme: isDarkTheme,
                                textColor: textColor,
                              ),
                              Divider(
                                height: 1,
                                color: dividerColor,
                                indent: 62.w,
                                endIndent: 14.w,
                              ),
                              SettingsTile(
                                icon: Icons.queue_music_rounded,
                                title: 'Playlists',
                                onTap: () {
                                  Navigator.of(context, rootNavigator: true)
                                      .push(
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
                        _buildSectionLabel('Privacy & Security', subColor),
                        SizedBox(height: 10.h),
                        GlassSurface(
                          borderRadius: 18.r,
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
                                height: 1,
                                color: dividerColor,
                                indent: 62.w,
                                endIndent: 14.w,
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
                        _buildSectionLabel('Support', subColor),
                        SizedBox(height: 10.h),
                        GlassSurface(
                          borderRadius: 18.r,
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
                                height: 1,
                                color: dividerColor,
                                indent: 62.w,
                                endIndent: 14.w,
                              ),
                              SettingsTile(
                                icon: Icons.info_outline_rounded,
                                title: 'About App',
                                onTap: () => _showInfoDialog(
                                  context,
                                  title: 'Lumen Lyric',
                                  subtitle: 'Version 1.0.0',
                                  showLogo: true,
                                  body:
                                      'A minimalist offline player for your local device videos, photos, and audio. All media stays privately on your device.',
                                ),
                                isDarkTheme: isDarkTheme,
                                isLast: true,
                                textColor: textColor,
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: 160.h),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text, Color color) {
    return Padding(
      padding: EdgeInsets.only(left: 4.w),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.sp,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: color,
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
      activeThumbColor: Colors.black,
      activeTrackColor: Colors.white,
      onChanged: (value) async {
        setState(() => _localValue = value);
        await Future.delayed(const Duration(milliseconds: 120));
        if (!mounted) return;
        final notifier = ref.read(themeModeProvider.notifier);
        notifier.state = value ? ThemeMode.dark : ThemeMode.light;
        saveThemeToPrefs(ref, notifier.state);
      },
    );
  }
}
