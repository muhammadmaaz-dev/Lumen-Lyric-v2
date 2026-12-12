import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/provider/home_provider.dart';
import 'package:musicapp/widgets/playlist_dialog.dart';
import 'package:musicapp/widgets/video_options_sheet.dart';
import 'package:share_plus/share_plus.dart';

class PhotoViewerScreen extends ConsumerStatefulWidget {
  final LocalVideoModel photo;
  final List<LocalVideoModel>? photos;
  final int initialIndex;
  final Uint8List? initialThumbnailBytes;
  final String? heroTagPrefix;

  const PhotoViewerScreen({
    super.key,
    required this.photo,
    this.photos,
    this.initialIndex = 0,
    this.initialThumbnailBytes,
    this.heroTagPrefix,
  });

  @override
  ConsumerState<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends ConsumerState<PhotoViewerScreen>
    with SingleTickerProviderStateMixin {
  late final List<LocalVideoModel> _items;
  late final PageController _pageController;
  late final AnimationController _snapBackController;
  Animation<double>? _snapBackAnimation;

  late int _currentIndex;
  bool _showOverlay = true;
  bool _isZoomed = false;
  double _dragOffsetY = 0.0;
  bool _isDraggingVertically = false;

  LocalVideoModel get _currentPhoto => _items[_currentIndex];

  static const SystemUiOverlayStyle _viewerOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.black,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  @override
  void initState() {
    super.initState();
    _items = (widget.photos != null && widget.photos!.isNotEmpty)
        ? widget.photos!
        : [widget.photo];
    _currentIndex = widget.initialIndex.clamp(0, _items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);

    _snapBackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(() {
        if (_snapBackAnimation != null && mounted) {
          setState(() => _dragOffsetY = _snapBackAnimation!.value);
        }
      });
  }

  @override
  void dispose() {
    _snapBackController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onVerticalDragStart(DragStartDetails details) {
    if (_isZoomed) return;
    _snapBackController.stop();
    setState(() {
      _isDraggingVertically = true;
    });
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_isZoomed || !_isDraggingVertically) return;
    setState(() {
      _dragOffsetY += details.delta.dy;
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    if (!_isDraggingVertically) return;
    final velocityY = details.primaryVelocity ?? 0.0;
    final shouldDismiss = _dragOffsetY.abs() > 110 || velocityY.abs() > 650;

    if (shouldDismiss) {
      Navigator.of(context).pop();
      return;
    }

    _snapBackAnimation = Tween<double>(begin: _dragOffsetY, end: 0.0).animate(
      CurvedAnimation(parent: _snapBackController, curve: Curves.easeOutCubic),
    );
    setState(() {
      _isDraggingVertically = false;
    });
    _snapBackController.forward(from: 0.0);
  }

  Future<void> _shareCurrentPhoto() async {
    try {
      final file = await _currentPhoto.getFile();
      if (file == null || !await file.exists()) {
        Fluttertoast.showToast(msg: 'Photo file not accessible');
        return;
      }
      await Share.shareXFiles([XFile(file.path)], text: _currentPhoto.title);
    } catch (_) {
      Fluttertoast.showToast(msg: 'Could not share photo');
    }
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
  Widget build(BuildContext context) {
    final dragProgress = (_dragOffsetY.abs() / 320.0).clamp(0.0, 1.0);
    final backdropOpacity = (1.0 - dragProgress * 0.78).clamp(0.22, 1.0);
    final contentScale = (1.0 - dragProgress * 0.22).clamp(0.78, 1.0);
    final overlayVisible = _showOverlay && !_isDraggingVertically && _dragOffsetY.abs() < 4;

    final subtitleParts = [
      _currentPhoto.folderName,
      if (_currentPhoto.width > 0 && _currentPhoto.height > 0)
        '${_currentPhoto.width} × ${_currentPhoto.height}',
      _formatDate(_currentPhoto.dateModified),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _viewerOverlayStyle,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Smoothly fading AMOLED black backdrop
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: backdropOpacity),
              ),
            ),

            // Swipeable & vertically draggable photo pager
            GestureDetector(
              onVerticalDragStart: _onVerticalDragStart,
              onVerticalDragUpdate: _onVerticalDragUpdate,
              onVerticalDragEnd: _onVerticalDragEnd,
              child: Transform.translate(
                offset: Offset(0, _dragOffsetY),
                child: Transform.scale(
                  scale: contentScale,
                  child: PageView.builder(
                    controller: _pageController,
                    physics: _isZoomed
                        ? const NeverScrollableScrollPhysics()
                        : const BouncingScrollPhysics(),
                    itemCount: _items.length,
                    onPageChanged: (index) {
                      setState(() {
                        _currentIndex = index;
                        _isZoomed = false;
                      });
                    },
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final isInitial = item.id == widget.photo.id;
                      final heroTag = widget.heroTagPrefix != null
                          ? '${widget.heroTagPrefix}${item.id}'
                          : null;

                      return _ZoomablePhotoPage(
                        photo: item,
                        heroTag: heroTag,
                        initialThumbnailBytes:
                            isInitial ? widget.initialThumbnailBytes : null,
                        onTap: () =>
                            setState(() => _showOverlay = !_showOverlay),
                        onZoomChanged: (zoomed) {
                          if (_isZoomed != zoomed && index == _currentIndex) {
                            setState(() => _isZoomed = zoomed);
                          }
                        },
                      );
                    },
                  ),
                ),
              ),
            ),

            // Top & Bottom Minimalist Overlay
            IgnorePointer(
              ignoring: !overlayVisible,
              child: AnimatedOpacity(
                opacity: overlayVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top Bar
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.78),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 6.h,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.arrow_back,
                                  color: Colors.white,
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                              SizedBox(width: 4.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _currentPhoto.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      _items.length > 1
                                          ? '${_currentIndex + 1} / ${_items.length}'
                                          : _currentPhoto.folderName,
                                      style: TextStyle(
                                        color: Colors.white60,
                                        fontSize: 11.sp,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.more_vert,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  VideoOptionsSheet.show(
                                    context,
                                    video: _currentPhoto,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Bottom Bar
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.85),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 12.h),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                subtitleParts.join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 11.sp,
                                ),
                              ),
                              SizedBox(height: 12.h),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  _bottomAction(
                                    icon: Icons.share_outlined,
                                    label: 'Share',
                                    onTap: _shareCurrentPhoto,
                                  ),
                                  _bottomAction(
                                    icon: Icons.playlist_add_rounded,
                                    label: 'Playlist',
                                    onTap: () {
                                      PlaylistSelectorDialog.showForVideo(
                                        context,
                                        _currentPhoto.id,
                                      );
                                    },
                                  ),
                                  _bottomAction(
                                    icon: Icons.info_outline,
                                    label: 'Details',
                                    onTap: () {
                                      VideoOptionsSheet.show(
                                        context,
                                        video: _currentPhoto,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 22.sp),
            SizedBox(height: 4.h),
            Text(
              label,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomablePhotoPage extends ConsumerStatefulWidget {
  final LocalVideoModel photo;
  final String? heroTag;
  final Uint8List? initialThumbnailBytes;
  final VoidCallback onTap;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomablePhotoPage({
    required this.photo,
    this.heroTag,
    this.initialThumbnailBytes,
    required this.onTap,
    required this.onZoomChanged,
  });

  @override
  ConsumerState<_ZoomablePhotoPage> createState() => _ZoomablePhotoPageState();
}

class _ZoomablePhotoPageState extends ConsumerState<_ZoomablePhotoPage> {
  final TransformationController _transformController =
      TransformationController();
  File? _file;
  Uint8List? _thumbBytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _thumbBytes =
        widget.initialThumbnailBytes ??
        ref.read(homeProvider.notifier).getCachedThumbnail(widget.photo.id);
    _transformController.addListener(_handleTransformChange);
    _loadFile();
  }

  @override
  void dispose() {
    _transformController.removeListener(_handleTransformChange);
    _transformController.dispose();
    super.dispose();
  }

  void _handleTransformChange() {
    final zoomed = _transformController.value.getMaxScaleOnAxis() > 1.05;
    widget.onZoomChanged(zoomed);
  }

  Future<void> _loadFile() async {
    try {
      // Load thumbnail if not yet cached for swiped-to pages
      if (_thumbBytes == null) {
        final loadedThumb = await ref
            .read(homeProvider.notifier)
            .loadThumbnail(widget.photo, square: true);
        if (mounted && loadedThumb != null && _file == null) {
          setState(() => _thumbBytes = loadedThumb);
        }
      }

      final file = await widget.photo.getFile();
      if (!mounted) return;
      if (file != null && await file.exists()) {
        setState(() => _file = file);
      } else {
        setState(() => _failed = true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _failed = true);
      }
    }
  }

  void _handleDoubleTap() {
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    if (currentScale > 1.1) {
      _transformController.value = Matrix4.identity();
    } else {
      _transformController.value = Matrix4.diagonal3Values(2.5, 2.5, 1.0);
    }
  }

  Widget _buildImageStack() {
    final thumbWidget = _thumbBytes != null
        ? Image.memory(
            _thumbBytes!,
            fit: BoxFit.contain,
            gaplessPlayback: true,
          )
        : const SizedBox.shrink();

    if (_file == null) {
      return thumbWidget;
    }

    return Stack(
      alignment: Alignment.center,
      fit: StackFit.passthrough,
      children: [
        if (_thumbBytes != null) thumbWidget,
        Image.file(
          _file!,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded) return child;
            return AnimatedOpacity(
              opacity: frame != null ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              child: child,
            );
          },
          errorBuilder: (_, __, ___) => _thumbBytes != null
              ? thumbWidget
              : Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white54,
                  size: 52.sp,
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_failed && _thumbBytes == null) {
      return GestureDetector(
        onTap: widget.onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 52.sp,
              ),
              SizedBox(height: 12.h),
              Text(
                'Photo could not be loaded',
                style: TextStyle(color: Colors.white70, fontSize: 14.sp),
              ),
            ],
          ),
        ),
      );
    }

    Widget imageContent = Center(child: _buildImageStack());
    if (widget.heroTag != null) {
      imageContent = Hero(
        tag: widget.heroTag!,
        child: Material(type: MaterialType.transparency, child: imageContent),
      );
    }

    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _transformController,
        minScale: 1.0,
        maxScale: 4.0,
        child: imageContent,
      ),
    );
  }
}
