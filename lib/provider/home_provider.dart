import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'package:flutter_riverpod/legacy.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/services/storage_permission_service.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeState {
  final List<LocalVideoModel> allMedia;
  final List<VideoFolderModel> folders;
  final List<String> recentVideoIds;
  final bool showVideos;
  final bool showPhotos;
  final bool isLoading;
  final bool isLoaded;
  final VisualMediaPermissionStatus permissionStatus;
  final String? errorMessage;

  const HomeState({
    this.allMedia = const [],
    this.folders = const [],
    this.recentVideoIds = const [],
    this.showVideos = true,
    this.showPhotos = true,
    this.isLoading = true,
    this.isLoaded = false,
    this.permissionStatus = const VisualMediaPermissionStatus(
      video: MediaPermissionState.denied,
      photo: MediaPermissionState.denied,
    ),
    this.errorMessage,
  });

  bool get hasPermission => permissionStatus.hasAnyAccess;
  bool get isPermanentlyDenied => permissionStatus.isPermanentlyDenied;

  List<LocalVideoModel> get videos =>
      allMedia.where((item) => item.isVideo).toList();

  List<LocalVideoModel> get photos =>
      allMedia.where((item) => item.isPhoto).toList();

  List<LocalVideoModel> get filteredMedia {
    if (showVideos && showPhotos) return allMedia;
    if (showVideos) return videos;
    if (showPhotos) return photos;
    return allMedia;
  }

  List<MediaDateSection> get groupedFilteredMedia =>
      groupMediaByDate(filteredMedia);

  String get itemCountLabel {
    final count = filteredMedia.length;
    return '$count ${count == 1 ? 'item' : 'items'}';
  }

  HomeState copyWith({
    List<LocalVideoModel>? allMedia,
    List<VideoFolderModel>? folders,
    List<String>? recentVideoIds,
    bool? showVideos,
    bool? showPhotos,
    bool? isLoading,
    bool? isLoaded,
    VisualMediaPermissionStatus? permissionStatus,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HomeState(
      allMedia: allMedia ?? this.allMedia,
      folders: folders ?? this.folders,
      recentVideoIds: recentVideoIds ?? this.recentVideoIds,
      showVideos: showVideos ?? this.showVideos,
      showPhotos: showPhotos ?? this.showPhotos,
      isLoading: isLoading ?? this.isLoading,
      isLoaded: isLoaded ?? this.isLoaded,
      permissionStatus: permissionStatus ?? this.permissionStatus,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class HomeNotifier extends StateNotifier<HomeState> {
  HomeNotifier() : super(const HomeState());

  static const String _recentVideoIdsKey = 'recent_local_video_ids';
  static const int _maxThumbnailCache = 350;
  static const int _pageSize = 300;
  static const int _maxConcurrentThumbnailDecodes = 6;

  final StoragePermissionService _permissionService =
      StoragePermissionService.instance;
  final Map<String, Uint8List> _thumbnailCache = {};
  final Map<String, Future<Uint8List?>> _inFlightThumbnails = {};
  final Queue<Completer<void>> _decodeWaitQueue = Queue<Completer<void>>();
  int _activeDecodes = 0;

  Uint8List? getCachedThumbnail(String mediaId) => _thumbnailCache[mediaId];

  Future<void> _acquireDecodeSlot() async {
    if (_activeDecodes < _maxConcurrentThumbnailDecodes) {
      _activeDecodes++;
      return;
    }
    final completer = Completer<void>();
    _decodeWaitQueue.addLast(completer);
    await completer.future;
  }

  void _releaseDecodeSlot() {
    if (_decodeWaitQueue.isNotEmpty) {
      final next = _decodeWaitQueue.removeFirst();
      if (!next.isCompleted) {
        next.complete();
      }
    } else if (_activeDecodes > 0) {
      _activeDecodes--;
    }
  }

  Future<Uint8List?> loadThumbnail(
    LocalVideoModel item, {
    bool square = true,
  }) async {
    final cached = _thumbnailCache[item.id];
    if (cached != null) return cached;

    final existing = _inFlightThumbnails[item.id];
    if (existing != null) return existing;

    final future = _decodeThumbnailThrottled(item, square: square);
    _inFlightThumbnails[item.id] = future;
    try {
      return await future;
    } finally {
      _inFlightThumbnails.remove(item.id);
    }
  }

  Future<Uint8List?> _decodeThumbnailThrottled(
    LocalVideoModel item, {
    required bool square,
  }) async {
    await _acquireDecodeSlot();
    try {
      final bytes = await item.asset.thumbnailDataWithSize(
        square
            ? const ThumbnailSize.square(300)
            : const ThumbnailSize(360, 202),
        quality: 80,
      );
      if (bytes != null && bytes.isNotEmpty) {
        if (_thumbnailCache.length >= _maxThumbnailCache) {
          _thumbnailCache.remove(_thumbnailCache.keys.first);
        }
        _thumbnailCache[item.id] = bytes;
        return bytes;
      }
    } catch (_) {
      // Return null to show fallback icon
    } finally {
      _releaseDecodeSlot();
    }
    return null;
  }

  void clearThumbnailCache() {
    _thumbnailCache.clear();
  }

  /// Independent toggle for Videos filter; prevents deselecting both filters.
  void toggleVideos() {
    if (state.showVideos && !state.showPhotos) {
      // Keep at least one filter active (keep Videos selected)
      return;
    }
    state = state.copyWith(showVideos: !state.showVideos);
  }

  /// Independent toggle for Photos filter; prevents deselecting both filters.
  void togglePhotos() {
    if (state.showPhotos && !state.showVideos) {
      // Keep at least one filter active (keep Photos selected)
      return;
    }
    state = state.copyWith(showPhotos: !state.showPhotos);
  }

  Future<void> fetchLocalVideos({
    bool forceRefresh = false,
    bool requestPermission = true,
  }) async {
    if (state.isLoaded && !forceRefresh && state.hasPermission) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final permStatus = requestPermission
          ? await _permissionService.requestVisualMediaPermissions()
          : await _permissionService.checkVisualMediaPermissions();

      if (!permStatus.hasAnyAccess) {
        state = state.copyWith(
          isLoading: false,
          isLoaded: true,
          permissionStatus: permStatus,
          allMedia: const [],
          folders: const [],
        );
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final recentIds = prefs.getStringList(_recentVideoIdsKey) ?? [];

      final RequestType requestType;
      if (permStatus.hasVideoAccess && permStatus.hasPhotoAccess) {
        requestType = RequestType.common;
      } else if (permStatus.hasVideoAccess) {
        requestType = RequestType.video;
      } else {
        requestType = RequestType.image;
      }

      final filterOption = FilterOptionGroup(
        videoOption: const FilterOption(
          durationConstraint: DurationConstraint(min: Duration(seconds: 1)),
        ),
        orders: [
          const OrderOption(type: OrderOptionType.createDate, asc: false),
        ],
      );

      final albums = await PhotoManager.getAssetPathList(
        type: requestType,
        onlyAll: true,
        filterOption: filterOption,
      );

      if (albums.isEmpty) {
        state = state.copyWith(
          allMedia: const [],
          folders: const [],
          recentVideoIds: recentIds,
          isLoading: false,
          isLoaded: true,
          permissionStatus: permStatus,
        );
        return;
      }

      final allAlbum = albums.first;
      final totalCount = await allAlbum.assetCountAsync;

      final List<LocalVideoModel> mediaItems = [];
      final Set<String> seenIds = {};
      final Map<String, List<LocalVideoModel>> folderMap = {};

      for (int start = 0; start < totalCount; start += _pageSize) {
        final end = (start + _pageSize).clamp(0, totalCount);
        final assets = await allAlbum.getAssetListRange(start: start, end: end);

        for (final asset in assets) {
          if (asset.type != AssetType.video && asset.type != AssetType.image) {
            continue;
          }
          if (!seenIds.add(asset.id)) continue;
          final model = LocalVideoModel.fromAsset(asset);
          mediaItems.add(model);
          folderMap.putIfAbsent(model.folderName, () => []).add(model);
        }
      }

      // Ensure newest-first ordering across both photos and videos
      mediaItems.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));

      final folders = folderMap.entries
          .map((e) => VideoFolderModel(name: e.key, videos: e.value))
          .toList()
        ..sort((a, b) => b.count.compareTo(a.count));

      state = state.copyWith(
        allMedia: mediaItems,
        folders: folders,
        recentVideoIds: recentIds,
        isLoading: false,
        isLoaded: true,
        permissionStatus: permStatus,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        isLoaded: true,
        errorMessage: 'Unable to load local media. Please try again.',
      );
    }
  }

  Future<void> refresh() async {
    await fetchLocalVideos(forceRefresh: true, requestPermission: true);
  }

  /// Persist recently played video ID without mutating HomeState,
  /// preventing parent 4-column grid rebuilds during video transitions.
  Future<void> recordVideoPlayed(String videoId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getStringList(_recentVideoIdsKey) ?? const [];
      final updated = [
        videoId,
        ...current.where((id) => id != videoId),
      ].take(15).toList();
      await prefs.setStringList(_recentVideoIdsKey, updated);
    } catch (_) {
      // Ignore persistence error
    }
  }

  LocalVideoModel? getMediaById(String id) {
    for (final item in state.allMedia) {
      if (item.id == id) return item;
    }
    return null;
  }
}

final homeProvider = StateNotifierProvider<HomeNotifier, HomeState>((ref) {
  return HomeNotifier();
});
