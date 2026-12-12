import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:musicapp/controller/audio_controller.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/provider/home_provider.dart';
import 'package:musicapp/widgets/video_options_sheet.dart';
import 'package:video_player/video_player.dart';

class VideoPlayerScreen extends ConsumerStatefulWidget {
  final LocalVideoModel video;
  final List<LocalVideoModel>? playlist;
  final int initialIndex;
  final Uint8List? initialThumbnailBytes;
  final String? heroTagPrefix;

  const VideoPlayerScreen({
    super.key,
    required this.video,
    this.playlist,
    this.initialIndex = 0,
    this.initialThumbnailBytes,
    this.heroTagPrefix,
  });

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _controller;
  late List<LocalVideoModel> _queue;
  late int _currentIndex;
  late final AnimationController _snapBackController;
  Animation<double>? _snapBackAnimation;

  Uint8List? _currentThumbnail;
  bool _isVideoReady = false;
  String? _errorMessage;
  bool _showControls = true;
  bool _isMuted = false;
  bool _isFullscreen = false;
  bool _fillScreen = false;
  double _playbackSpeed = 1.0;

  bool _isDraggingSlider = false;
  double _dragPositionMs = 0;

  double _dragOffsetY = 0.0;
  bool _isDraggingVertically = false;

  String? _seekIndicatorText;
  Timer? _hideControlsTimer;
  Timer? _seekIndicatorTimer;

  static const List<double> _speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  static const SystemUiOverlayStyle _playerOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.black,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  LocalVideoModel get _currentVideo => _queue[_currentIndex];
  bool get _hasPrevious => _currentIndex > 0;
  bool get _hasNext => _currentIndex < _queue.length - 1;

  @override
  void initState() {
    super.initState();
    _queue = (widget.playlist != null && widget.playlist!.isNotEmpty)
        ? widget.playlist!
        : [widget.video];
    _currentIndex = widget.initialIndex.clamp(0, _queue.length - 1);

    // Grab already-cached thumbnail immediately for zero black-frame stutter
    _currentThumbnail =
        widget.initialThumbnailBytes ??
        ref.read(homeProvider.notifier).getCachedThumbnail(_currentVideo.id);

    _snapBackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(() {
        if (_snapBackAnimation != null && mounted) {
          setState(() => _dragOffsetY = _snapBackAnimation!.value);
        }
      });

    // Pause background audio cleanly when video playback begins
    if (AudioController.instance.isPlaying.value) {
      AudioController.instance.pauseSong();
    }

    _initializeVideo(_currentVideo);
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _seekIndicatorTimer?.cancel();
    _snapBackController.dispose();
    _controller?.removeListener(_onControllerUpdated);
    _controller?.dispose();
    if (_isFullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
    super.dispose();
  }

  Future<void> _initializeVideo(LocalVideoModel video) async {
    final cachedThumb = ref
        .read(homeProvider.notifier)
        .getCachedThumbnail(video.id);

    setState(() {
      if (cachedThumb != null) {
        _currentThumbnail = cachedThumb;
      }
      _isVideoReady = false;
      _errorMessage = null;
      _showControls = true;
    });

    final oldController = _controller;
    if (oldController != null) {
      oldController.removeListener(_onControllerUpdated);
      await oldController.dispose();
      _controller = null;
    }

    try {
      final file = await video.getFile();
      if (file == null || !await file.exists()) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'This video file could not be found on your device.';
        });
        return;
      }

      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      controller.addListener(_onControllerUpdated);
      await controller.setPlaybackSpeed(_playbackSpeed);
      await controller.setVolume(_isMuted ? 0.0 : 1.0);
      await controller.play();

      // Persists quietly without rebuilding Home grid
      ref.read(homeProvider.notifier).recordVideoPlayed(video.id);

      setState(() {
        _controller = controller;
        _isVideoReady = true;
      });
      _scheduleHideControls();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to play this video format.';
      });
    }
  }

  void _onControllerUpdated() {
    if (!mounted) return;
    final ctrl = _controller;
    if (ctrl == null) return;

    final value = ctrl.value;
    if (value.isInitialized &&
        !value.isPlaying &&
        value.duration > Duration.zero &&
        value.position >= value.duration) {
      if (_hasNext) {
        _playAtIndex(_currentIndex + 1);
        return;
      } else if (!_showControls) {
        setState(() => _showControls = true);
      }
    }

    if (!_isDraggingSlider) {
      setState(() {});
    }
  }

  void _playAtIndex(int index) {
    if (index < 0 || index >= _queue.length) return;
    setState(() {
      _currentIndex = index;
    });
    _initializeVideo(_queue[index]);
  }

  void _onVerticalDragStart(DragStartDetails details) {
    if (_isFullscreen || _isDraggingSlider) return;
    _snapBackController.stop();
    _hideControlsTimer?.cancel();
    setState(() {
      _isDraggingVertically = true;
    });
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_isFullscreen || !_isDraggingVertically) return;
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
    _scheduleHideControls();
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _scheduleHideControls();
    } else {
      _hideControlsTimer?.cancel();
    }
  }

  void _scheduleHideControls() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted &&
          _controller != null &&
          _controller!.value.isPlaying &&
          !_isDraggingSlider &&
          !_isDraggingVertically) {
        setState(() => _showControls = false);
      }
    });
  }

  void _togglePlayPause() {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;

    if (ctrl.value.isPlaying) {
      ctrl.pause();
      _hideControlsTimer?.cancel();
      setState(() => _showControls = true);
    } else {
      if (ctrl.value.position >= ctrl.value.duration) {
        ctrl.seekTo(Duration.zero);
      }
      ctrl.play();
      _scheduleHideControls();
    }
  }

  Future<void> _seekBy(Duration delta) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;

    final current = ctrl.value.position;
    final total = ctrl.value.duration;
    var target = current + delta;
    if (target < Duration.zero) target = Duration.zero;
    if (target > total) target = total;

    await ctrl.seekTo(target);
    _showSeekBadge(delta.isNegative ? '-10s' : '+10s');
    _scheduleHideControls();
  }

  void _showSeekBadge(String text) {
    _seekIndicatorTimer?.cancel();
    setState(() => _seekIndicatorText = text);
    _seekIndicatorTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) {
        setState(() => _seekIndicatorText = null);
      }
    });
  }

  void _toggleMute() {
    final ctrl = _controller;
    setState(() {
      _isMuted = !_isMuted;
    });
    ctrl?.setVolume(_isMuted ? 0.0 : 1.0);
    _scheduleHideControls();
  }

  void _cyclePlaybackSpeed() {
    final currentIdx = _speedOptions.indexOf(_playbackSpeed);
    final nextIdx = (currentIdx + 1) % _speedOptions.length;
    final nextSpeed = _speedOptions[nextIdx];
    setState(() {
      _playbackSpeed = nextSpeed;
    });
    _controller?.setPlaybackSpeed(nextSpeed);
    _scheduleHideControls();
  }

  void _toggleFullscreen() {
    setState(() {
      _isFullscreen = !_isFullscreen;
    });
    if (_isFullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
    _scheduleHideControls();
  }

  String _formatDuration(Duration d) {
    if (d.isNegative) return '00:00';
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  Widget _buildMediaViewport(VideoPlayerController? ctrl, bool isReady) {
    final naturalAspect =
        (isReady && ctrl != null && ctrl.value.aspectRatio > 0)
            ? ctrl.value.aspectRatio
            : (_currentVideo.width > 0 && _currentVideo.height > 0)
            ? _currentVideo.width / _currentVideo.height
            : 16 / 9;

    final Widget videoLayer = (isReady && ctrl != null)
        ? (_fillScreen
              ? SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: ctrl.value.size.width,
                      height: ctrl.value.size.height,
                      child: VideoPlayer(ctrl),
                    ),
                  ),
                )
              : AspectRatio(
                  aspectRatio: naturalAspect,
                  child: VideoPlayer(ctrl),
                ))
        : const SizedBox.shrink();

    final Widget thumbLayer = _currentThumbnail != null
        ? (_fillScreen
              ? SizedBox.expand(
                  child: Image.memory(
                    _currentThumbnail!,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                )
              : AspectRatio(
                  aspectRatio: naturalAspect,
                  child: Image.memory(
                    _currentThumbnail!,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                ))
        : const SizedBox.shrink();

    Widget viewport = Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Immediate thumbnail frame eliminates black screen + spinner flash
          if (_currentThumbnail != null)
            AnimatedOpacity(
              opacity: _isVideoReady ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              child: thumbLayer,
            ),

          // Cross-fade into live video playback once initialized
          AnimatedOpacity(
            opacity: _isVideoReady ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: videoLayer,
          ),
        ],
      ),
    );

    if (widget.heroTagPrefix != null) {
      viewport = Hero(
        tag: '${widget.heroTagPrefix}${_currentVideo.id}',
        child: Material(type: MaterialType.transparency, child: viewport),
      );
    }

    return viewport;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    final isReady = _isVideoReady && ctrl != null && ctrl.value.isInitialized;
    final position = isReady ? ctrl.value.position : Duration.zero;
    final duration = isReady
        ? ctrl.value.duration
        : Duration(milliseconds: _currentVideo.durationMs);
    final isPlaying = isReady && ctrl.value.isPlaying;

    final dragProgress = (_dragOffsetY.abs() / 320.0).clamp(0.0, 1.0);
    final backdropOpacity = (1.0 - dragProgress * 0.78).clamp(0.22, 1.0);
    final contentScale = (1.0 - dragProgress * 0.22).clamp(0.78, 1.0);
    final controlsVisible =
        (_showControls || _errorMessage != null) &&
        !_isDraggingVertically &&
        _dragOffsetY.abs() < 4;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _playerOverlayStyle,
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

            // Video surface + immediate thumbnail placeholder with drag-to-dismiss
            GestureDetector(
              onVerticalDragStart: _onVerticalDragStart,
              onVerticalDragUpdate: _onVerticalDragUpdate,
              onVerticalDragEnd: _onVerticalDragEnd,
              child: Transform.translate(
                offset: Offset(0, _dragOffsetY),
                child: Transform.scale(
                  scale: contentScale,
                  child: _errorMessage != null
                      ? _buildErrorView()
                      : _buildMediaViewport(ctrl, isReady),
                ),
              ),
            ),

            // Gesture layer (tap to toggle controls, double-tap left/right to seek)
            if (_errorMessage == null)
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onVerticalDragStart: _onVerticalDragStart,
                onVerticalDragUpdate: _onVerticalDragUpdate,
                onVerticalDragEnd: _onVerticalDragEnd,
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: _toggleControls,
                        onDoubleTap: () =>
                            _seekBy(const Duration(seconds: -10)),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: _toggleControls,
                        onDoubleTap: () =>
                            _seekBy(const Duration(seconds: 10)),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ),
              ),

            // Double-tap seek badge
            if (_seekIndicatorText != null)
              Center(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 18.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    _seekIndicatorText!,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

            // Controls overlay (smooth fade-in, constant layout)
            IgnorePointer(
              ignoring: !controlsVisible,
              child: AnimatedOpacity(
                opacity: controlsVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.75),
                        Colors.black.withValues(alpha: 0.12),
                        Colors.black.withValues(alpha: 0.12),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                      stops: const [0.0, 0.25, 0.72, 1.0],
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Top Bar
                        Padding(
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
                                      _currentVideo.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      _currentVideo.folderName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white60,
                                        fontSize: 11.sp,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: _cyclePlaybackSpeed,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 5.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(14.r),
                                  ),
                                  child: Text(
                                    '${_playbackSpeed}x',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.more_vert,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  _hideControlsTimer?.cancel();
                                  VideoOptionsSheet.show(
                                    context,
                                    video: _currentVideo,
                                    onPlay: () {
                                      if (!isPlaying) _togglePlayPause();
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        // Center Playback Controls (always laid out cleanly without jump)
                        if (_errorMessage == null)
                          AnimatedOpacity(
                            opacity: isReady ? 1.0 : 0.65,
                            duration: const Duration(milliseconds: 200),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (_queue.length > 1)
                                  IconButton(
                                    iconSize: 30.sp,
                                    color: _hasPrevious
                                        ? Colors.white
                                        : Colors.white30,
                                    icon: const Icon(
                                      Icons.skip_previous_rounded,
                                    ),
                                    onPressed: _hasPrevious
                                        ? () => _playAtIndex(_currentIndex - 1)
                                        : null,
                                  ),
                                SizedBox(width: 8.w),
                                IconButton(
                                  iconSize: 32.sp,
                                  color: Colors.white,
                                  icon: const Icon(Icons.replay_10_rounded),
                                  onPressed: isReady
                                      ? () => _seekBy(
                                          const Duration(seconds: -10),
                                        )
                                      : null,
                                ),
                                SizedBox(width: 18.w),
                                GestureDetector(
                                  onTap: isReady ? _togglePlayPause : null,
                                  child: Container(
                                    width: 60.w,
                                    height: 60.w,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.black,
                                      size: 34.sp,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 18.w),
                                IconButton(
                                  iconSize: 32.sp,
                                  color: Colors.white,
                                  icon: const Icon(Icons.forward_10_rounded),
                                  onPressed: isReady
                                      ? () => _seekBy(
                                          const Duration(seconds: 10),
                                        )
                                      : null,
                                ),
                                SizedBox(width: 8.w),
                                if (_queue.length > 1)
                                  IconButton(
                                    iconSize: 30.sp,
                                    color: _hasNext
                                        ? Colors.white
                                        : Colors.white30,
                                    icon: const Icon(Icons.skip_next_rounded),
                                    onPressed: _hasNext
                                        ? () => _playAtIndex(_currentIndex + 1)
                                        : null,
                                  ),
                              ],
                            ),
                          )
                        else
                          const SizedBox.shrink(),

                        // Bottom Seek Bar & Utility Controls (present from frame 0 for zero layout jump)
                        if (_errorMessage == null)
                          Padding(
                            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 10.h),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: Colors.white,
                                    inactiveTrackColor: Colors.white24,
                                    thumbColor: Colors.white,
                                    trackHeight: 4.h,
                                    thumbShape: RoundSliderThumbShape(
                                      enabledThumbRadius: 6.r,
                                    ),
                                    overlayShape: SliderComponentShape.noOverlay,
                                  ),
                                  child: Slider(
                                    min: 0,
                                    max: duration.inMilliseconds > 0
                                        ? duration.inMilliseconds.toDouble()
                                        : 1.0,
                                    value: _isDraggingSlider
                                        ? _dragPositionMs.clamp(
                                            0.0,
                                            duration.inMilliseconds > 0
                                                ? duration.inMilliseconds
                                                      .toDouble()
                                                : 1.0,
                                          )
                                        : position.inMilliseconds
                                              .toDouble()
                                              .clamp(
                                                0.0,
                                                duration.inMilliseconds > 0
                                                    ? duration.inMilliseconds
                                                          .toDouble()
                                                    : 1.0,
                                              ),
                                    onChangeStart: isReady
                                        ? (val) {
                                            _hideControlsTimer?.cancel();
                                            setState(() {
                                              _isDraggingSlider = true;
                                              _dragPositionMs = val;
                                            });
                                          }
                                        : null,
                                    onChanged: isReady
                                        ? (val) {
                                            setState(() {
                                              _dragPositionMs = val;
                                            });
                                          }
                                        : null,
                                    onChangeEnd: isReady
                                        ? (val) async {
                                            await ctrl.seekTo(
                                              Duration(
                                                milliseconds: val.toInt(),
                                              ),
                                            );
                                            if (!mounted) return;
                                            setState(() {
                                              _isDraggingSlider = false;
                                            });
                                            _scheduleHideControls();
                                          }
                                        : null,
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                Row(
                                  children: [
                                    Text(
                                      '${_formatDuration(_isDraggingSlider ? Duration(milliseconds: _dragPositionMs.toInt()) : position)} / ${_formatDuration(duration)}',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12.sp,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const Spacer(),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        _isMuted
                                            ? Icons.volume_off_rounded
                                            : Icons.volume_up_rounded,
                                        color: Colors.white,
                                        size: 22.sp,
                                      ),
                                      onPressed: _toggleMute,
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        _fillScreen
                                            ? Icons.fit_screen_rounded
                                            : Icons.crop_free_rounded,
                                        color: Colors.white,
                                        size: 21.sp,
                                      ),
                                      onPressed: () {
                                        setState(
                                          () => _fillScreen = !_fillScreen,
                                        );
                                        _scheduleHideControls();
                                      },
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        _isFullscreen
                                            ? Icons.fullscreen_exit_rounded
                                            : Icons.fullscreen_rounded,
                                        color: Colors.white,
                                        size: 24.sp,
                                      ),
                                      onPressed: _toggleFullscreen,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.videocam_off_outlined,
              color: Colors.white54,
              size: 56.sp,
            ),
            SizedBox(height: 16.h),
            Text(
              'Playback Unavailable',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              _errorMessage ?? 'Unable to play this video.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 13.sp),
            ),
            SizedBox(height: 20.h),
            ElevatedButton(
              onPressed: () => _initializeVideo(_currentVideo),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
                elevation: 0,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
