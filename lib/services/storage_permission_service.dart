import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart';

enum MediaPermissionState { granted, denied, permanentlyDenied }

class VisualMediaPermissionStatus {
  final MediaPermissionState video;
  final MediaPermissionState photo;

  const VisualMediaPermissionStatus({
    required this.video,
    required this.photo,
  });

  bool get hasVideoAccess => video == MediaPermissionState.granted;
  bool get hasPhotoAccess => photo == MediaPermissionState.granted;
  bool get hasAnyAccess => hasVideoAccess || hasPhotoAccess;
  bool get isPermanentlyDenied =>
      !hasAnyAccess &&
      (video == MediaPermissionState.permanentlyDenied ||
          photo == MediaPermissionState.permanentlyDenied);
}

/// Handles scoped runtime media permissions for local video, photo, and audio access.
/// - Android 13+ (API 33+): READ_MEDIA_VIDEO, READ_MEDIA_IMAGES, READ_MEDIA_AUDIO
/// - Android <= 12 (API <= 32): READ_EXTERNAL_STORAGE
/// - iOS: Photos & Media library permissions
class StoragePermissionService {
  static final StoragePermissionService instance =
      StoragePermissionService._internal();
  factory StoragePermissionService() => instance;
  StoragePermissionService._internal();

  int? _cachedSdkVersion;

  Future<int> get androidSdkVersion async {
    if (!Platform.isAndroid) return 0;
    if (_cachedSdkVersion != null) return _cachedSdkVersion!;

    try {
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      _cachedSdkVersion = androidInfo.version.sdkInt;
      return _cachedSdkVersion!;
    } catch (_) {
      return 33;
    }
  }

  /// Check current local audio permission without prompting.
  Future<MediaPermissionState> checkAudioPermission() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return MediaPermissionState.granted;
    }

    if (Platform.isAndroid) {
      final sdk = await androidSdkVersion;
      final status = sdk >= 33
          ? await Permission.audio.status
          : await Permission.storage.status;
      return _mapStatus(status);
    }

    final status = await Permission.mediaLibrary.status;
    return _mapStatus(status);
  }

  /// Request local audio permission (scoped READ_MEDIA_AUDIO on Android 13+).
  Future<MediaPermissionState> requestAudioPermission() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return MediaPermissionState.granted;
    }

    if (Platform.isAndroid) {
      final sdk = await androidSdkVersion;
      final permission = sdk >= 33 ? Permission.audio : Permission.storage;
      final current = await permission.status;
      if (current.isGranted) return MediaPermissionState.granted;
      final result = await permission.request();
      return _mapStatus(result);
    }

    final result = await Permission.mediaLibrary.request();
    return _mapStatus(result);
  }

  /// Check current local video permission without prompting.
  Future<MediaPermissionState> checkVideoPermission() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return MediaPermissionState.granted;
    }

    if (Platform.isAndroid) {
      final sdk = await androidSdkVersion;
      final status = sdk >= 33
          ? await Permission.videos.status
          : await Permission.storage.status;
      return _mapStatus(status);
    }

    final status = await Permission.photos.status;
    return _mapStatus(status);
  }

  /// Check current local image/photo permission without prompting.
  Future<MediaPermissionState> checkImagePermission() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return MediaPermissionState.granted;
    }

    if (Platform.isAndroid) {
      final sdk = await androidSdkVersion;
      final status = sdk >= 33
          ? await Permission.photos.status
          : await Permission.storage.status;
      return _mapStatus(status);
    }

    final status = await Permission.photos.status;
    return _mapStatus(status);
  }

  /// Check both video and photo permissions without prompting.
  Future<VisualMediaPermissionStatus> checkVisualMediaPermissions() async {
    final video = await checkVideoPermission();
    final photo = await checkImagePermission();
    return VisualMediaPermissionStatus(video: video, photo: photo);
  }

  /// Request both local video and photo permissions cleanly.
  Future<VisualMediaPermissionStatus> requestVisualMediaPermissions() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return const VisualMediaPermissionStatus(
        video: MediaPermissionState.granted,
        photo: MediaPermissionState.granted,
      );
    }

    if (Platform.isAndroid) {
      final sdk = await androidSdkVersion;
      if (sdk >= 33) {
        final results = await [
          Permission.videos,
          Permission.photos,
        ].request();
        return VisualMediaPermissionStatus(
          video: _mapStatus(
            results[Permission.videos] ?? PermissionStatus.denied,
          ),
          photo: _mapStatus(
            results[Permission.photos] ?? PermissionStatus.denied,
          ),
        );
      } else {
        final status = await Permission.storage.request();
        final mapped = _mapStatus(status);
        return VisualMediaPermissionStatus(video: mapped, photo: mapped);
      }
    }

    final ps = await PhotoManager.requestPermissionExtend(
      requestOption: const PermissionRequestOption(
        iosAccessLevel: IosAccessLevel.readWrite,
      ),
    );
    if (ps.hasAccess) {
      return const VisualMediaPermissionStatus(
        video: MediaPermissionState.granted,
        photo: MediaPermissionState.granted,
      );
    }
    final mapped = _mapStatus(await Permission.photos.status);
    return VisualMediaPermissionStatus(video: mapped, photo: mapped);
  }

  /// Request video, photo, and audio permissions cleanly.
  Future<bool> requestAllMediaPermissions() async {
    final visual = await requestVisualMediaPermissions();
    final audioState = await requestAudioPermission();
    return visual.hasVideoAccess &&
        visual.hasPhotoAccess &&
        audioState == MediaPermissionState.granted;
  }

  MediaPermissionState _mapStatus(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return MediaPermissionState.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return MediaPermissionState.permanentlyDenied;
    }
    return MediaPermissionState.denied;
  }

  Future<bool> openSettings() async {
    return openAppSettings();
  }
}
