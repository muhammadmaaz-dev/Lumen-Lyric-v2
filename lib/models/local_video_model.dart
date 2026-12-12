import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:photo_manager/photo_manager.dart';

enum LocalMediaType { video, photo }

class LocalVideoModel {
  final String id;
  final String title;
  final String folderName;
  final LocalMediaType type;
  final int durationMs;
  final int width;
  final int height;
  final DateTime dateAdded;
  final DateTime dateModified;
  final AssetEntity asset;

  const LocalVideoModel({
    required this.id,
    required this.title,
    required this.folderName,
    this.type = LocalMediaType.video,
    required this.durationMs,
    required this.width,
    required this.height,
    required this.dateAdded,
    required this.dateModified,
    required this.asset,
  });

  bool get isVideo => type == LocalMediaType.video;
  bool get isPhoto => type == LocalMediaType.photo;

  factory LocalVideoModel.fromAsset(AssetEntity asset, {String? folderName}) {
    final isPhotoAsset = asset.type == AssetType.image;
    final defaultTitle = isPhotoAsset ? 'Untitled Photo' : 'Untitled Video';
    final rawTitle = asset.title ?? defaultTitle;
    final cleanTitle = rawTitle.contains('.')
        ? p.basenameWithoutExtension(rawTitle)
        : rawTitle;

    final resolvedFolder = (folderName != null && folderName.isNotEmpty)
        ? folderName
        : _extractFolderName(asset.relativePath, isPhoto: isPhotoAsset);

    return LocalVideoModel(
      id: asset.id,
      title: cleanTitle.isEmpty ? defaultTitle : cleanTitle,
      folderName: resolvedFolder,
      type: isPhotoAsset ? LocalMediaType.photo : LocalMediaType.video,
      durationMs: isPhotoAsset ? 0 : asset.videoDuration.inMilliseconds,
      width: asset.width,
      height: asset.height,
      dateAdded: asset.createDateTime,
      dateModified: asset.modifiedDateTime,
      asset: asset,
    );
  }

  static String _extractFolderName(
    String? relativePath, {
    required bool isPhoto,
  }) {
    if (relativePath == null || relativePath.trim().isEmpty) {
      return isPhoto ? 'Photos' : 'Videos';
    }
    final cleaned = relativePath.replaceAll('\\', '/');
    final segments = cleaned
        .split('/')
        .where((s) => s.trim().isNotEmpty)
        .toList();
    if (segments.isEmpty) return isPhoto ? 'Photos' : 'Videos';
    return segments.last;
  }

  Future<File?> getFile() => asset.file;

  String get formattedDuration {
    if (isPhoto || durationMs <= 0) return '';
    final d = Duration(milliseconds: durationMs);
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get resolutionLabel {
    if (width <= 0 || height <= 0) return '';
    final shortSide = width < height ? width : height;
    if (shortSide >= 2160) return '4K';
    if (shortSide >= 1440) return '1440p';
    if (shortSide >= 1080) return '1080p';
    if (shortSide >= 720) return '720p';
    if (shortSide >= 480) return '480p';
    return '${shortSide}p';
  }
}

class VideoFolderModel {
  final String name;
  final List<LocalVideoModel> videos;

  const VideoFolderModel({required this.name, required this.videos});

  int get count => videos.length;
  LocalVideoModel? get coverVideo => videos.isNotEmpty ? videos.first : null;
}
