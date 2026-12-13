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
      width: asset.orientatedWidth > 0 ? asset.orientatedWidth : asset.width,
      height: asset.orientatedHeight > 0 ? asset.orientatedHeight : asset.height,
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

  DateTime get effectiveDate {
    final candidate = dateAdded.year > 1970 ? dateAdded : dateModified;
    return candidate.toLocal();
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

class MediaDateSection {
  final String key;
  final String title;
  final DateTime date;
  final List<LocalVideoModel> items;

  const MediaDateSection({
    required this.key,
    required this.title,
    required this.date,
    required this.items,
  });

  int get totalCount => items.length;
  int get videoCount => items.where((i) => i.isVideo).length;
  int get photoCount => items.where((i) => i.isPhoto).length;

  String get countSummary {
    final videos = videoCount;
    final photos = photoCount;
    if (videos > 0 && photos > 0) {
      return '$videos ${videos == 1 ? 'video' : 'videos'}, $photos ${photos == 1 ? 'photo' : 'photos'}';
    }
    if (videos > 0) {
      return '$videos ${videos == 1 ? 'video' : 'videos'}';
    }
    if (photos > 0) {
      return '$photos ${photos == 1 ? 'photo' : 'photos'}';
    }
    return '0 items';
  }
}

String formatMediaSectionDate(DateTime date, {DateTime? now}) {
  final reference = (now ?? DateTime.now()).toLocal();
  final today = DateTime(reference.year, reference.month, reference.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final target = DateTime(date.year, date.month, date.day);

  if (target == today) return 'Today';
  if (target == yesterday) return 'Yesterday';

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
  final monthLabel = months[target.month - 1];
  if (target.year == today.year) {
    return '${target.day} $monthLabel';
  }
  return '${target.day} $monthLabel ${target.year}';
}

List<MediaDateSection> groupMediaByDate(
  List<LocalVideoModel> items, {
  DateTime? now,
}) {
  if (items.isEmpty) return const [];

  final sorted = List<LocalVideoModel>.from(items)
    ..sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));

  final Map<String, List<LocalVideoModel>> grouped = {};
  final Map<String, DateTime> dates = {};

  for (final item in sorted) {
    final d = item.effectiveDate;
    final day = DateTime(d.year, d.month, d.day);
    final key =
        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    grouped.putIfAbsent(key, () => []).add(item);
    dates.putIfAbsent(key, () => day);
  }

  return grouped.entries.map((entry) {
    final day = dates[entry.key]!;
    return MediaDateSection(
      key: entry.key,
      title: formatMediaSectionDate(day, now: now),
      date: day,
      items: entry.value,
    );
  }).toList();
}

class VideoFolderModel {
  final String name;
  final List<LocalVideoModel> videos;

  const VideoFolderModel({required this.name, required this.videos});

  int get count => videos.length;
  LocalVideoModel? get coverVideo => videos.isNotEmpty ? videos.first : null;
}
