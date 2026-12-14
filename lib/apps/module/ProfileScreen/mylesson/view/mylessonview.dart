import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:maliaextention/apps/module/ProfileScreen/mylesson/controller/mylessoncontroller.dart';
import 'package:maliaextention/apps/module/bottomnavigation/controller/bottomnavigationcontroller.dart';
import 'package:maliaextention/color/colorstheam.dart';
import 'package:video_player/video_player.dart';

class Mylessonview extends GetView<Mylessoncontroller> {
  const Mylessonview({super.key});

  static const Color _background = Color(0xFFFAFAF9);
  static const Color _border = Color(0xFFEAE9E6);
  static const Color _gold = Color(0xFFD5C19D);

  String formatDuration(String? duration) {
    final value = double.tryParse(duration ?? '');
    if (value == null || value <= 0) {
      return 'Not available';
    }
    final totalSeconds = (value * 60).round();
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (minutes == 0) {
      return '${seconds}s';
    }
    return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'Urbanist',
        fontSize: 19.sp,
        fontWeight: FontWeight.w800,
        color: Colorstheam.nobelblack,
      ),
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18.sp, color: Colors.black54),
          SizedBox(width: 12.w),
          SizedBox(
            width: 105.w,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 12.sp,
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not available' : value,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: Colorstheam.nobelblack,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lesson = controller.lesson;
    final formattedDuration = formatDuration(lesson.duration);
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 64.h,
        titleSpacing: 0,
        title: Padding(
          padding: EdgeInsets.symmetric(horizontal: 18.w),
          child: Row(
            children: <Widget>[
              Material(
                color: Colorstheam.nobelblack,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Get.find<Bottomnavigationcontroller>().currentPage.value =
                        PageType.mycoursedetails;
                  },
                  child: SizedBox(
                    width: 37.w,
                    height: 37.w,
                    child: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Text(
                  'Lesson',
                  style: TextStyle(
                    fontFamily: 'Urbanist',
                    fontSize: 21.sp,
                    fontWeight: FontWeight.w800,
                    color: Colorstheam.nobelblack,
                  ),
                ),
              ),
              Icon(
                Icons.school_outlined,
                size: 21.sp,
                color: Colorstheam.nobelblack,
              ),
            ],
          ),
        ),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1.h),
          child: Container(height: 1.h, color: _border),
        ),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 1000.w),
            child: Padding(
              padding: EdgeInsets.all(18.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0EFEC),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: _border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Obx(() {
                        if (controller.isVideoLoading.value) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Colorstheam.nobelblack,
                            ),
                          );
                        }
                        final videoUrls = controller.videoUrls.toList();
                        if (videoUrls.isNotEmpty) {
                          return LessonVideoPlayer(videoUrls: videoUrls);
                        }
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              Icons.video_library_outlined,
                              size: 42.sp,
                              color: _gold,
                            ),
                            SizedBox(height: 10.h),
                            Text(
                              'Unable to load video',
                              style: TextStyle(
                                fontFamily: 'Urbanist',
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w800,
                                color: Colorstheam.nobelblack,
                              ),
                            ),
                            SizedBox(height: 5.h),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Text(
                                controller.videoError.value,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'DMSans',
                                  fontSize: 11.sp,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => controller.fetchTestVideoUrl(),
                              child: const Text('TRY AGAIN'),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                  SizedBox(height: 25.h),
                  Text(
                    lesson.title,
                    style: TextStyle(
                      fontFamily: 'Urbanist',
                      fontSize: 26.sp,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      color: Colorstheam.nobelblack,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 9.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: _border),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.access_time,
                          size: 16.sp,
                          color: Colors.black54,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          formattedDuration,
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: Colorstheam.nobelblack,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 28.h),
                  _sectionTitle('About this lesson'),
                  SizedBox(height: 10.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(15.w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: _border),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Text(
                      lesson.description.trim().isNotEmpty
                          ? lesson.description
                          : 'No lesson description is available from Kajabi.',
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 13.sp,
                        height: 1.7,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                  SizedBox(height: 28.h),
                  _sectionTitle('Lesson information'),
                  SizedBox(height: 12.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 15.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: _border),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Column(
                      children: <Widget>[
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            horizontal: 15.w,
                            vertical: 5.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: _border),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Column(children: <Widget>[]),
                        ),
                        _buildDataSection(
                          'Lesson API Attributes',
                          lesson.lessonAttributes,
                        ),

                        _buildDataSection(
                          'Lesson Relationships',
                          lesson.lessonRelationships,
                        ),

                        _buildDataSection(
                          'Media API Attributes',
                          lesson.mediaAttributes,
                        ),

                        _buildDataSection(
                          'Complete Lesson Response',
                          lesson.rawData,
                        ),

                        SizedBox(height: 30.h),
                        _infoRow(
                          icon: Icons.fingerprint,
                          label: 'Lesson ID',
                          value: lesson.id,
                        ),
                        Divider(height: 1, color: _border),

                        _infoRow(
                          icon: Icons.title,
                          label: 'Lesson title',
                          value: lesson.title,
                        ),
                        Divider(height: 1, color: _border),

                        _infoRow(
                          icon: Icons.info_outline,
                          label: 'Status',
                          value: lesson.status,
                        ),
                        Divider(height: 1, color: _border),

                        _infoRow(
                          icon: Icons.publish_outlined,
                          label: 'Publishing',
                          value: lesson.publishingOption,
                        ),
                        Divider(height: 1, color: _border),

                        _infoRow(
                          icon: Icons.sort,
                          label: 'Position',
                          value: lesson.position.toString(),
                        ),
                        Divider(height: 1, color: _border),

                        _infoRow(
                          icon: Icons.access_time,
                          label: 'Duration',
                          value: formattedDuration,
                        ),
                        Divider(height: 1, color: _border),

                        _infoRow(
                          icon: Icons.description_outlined,
                          label: 'Description',
                          value: lesson.description,
                        ),
                        Divider(height: 1, color: _border),

                        _infoRow(
                          icon: Icons.video_library_outlined,
                          label: 'Media ID',
                          value: lesson.mediaId ?? '',
                        ),
                        Divider(height: 1, color: _border),

                        _infoRow(
                          icon: Icons.category_outlined,
                          label: 'Media type',
                          value: lesson.mediaType ?? '',
                        ),
                        Divider(height: 1, color: _border),

                        _infoRow(
                          icon: Icons.link,
                          label: 'Media URL',
                          value: lesson.mediaUrl ?? '',
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: 30.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDataSection(String title, Map<String, dynamic> data) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: 18.h),
      padding: EdgeInsets.all(15.w),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 17.sp,
              fontWeight: FontWeight.w800,
              color: Colorstheam.nobelblack,
            ),
          ),
          SizedBox(height: 12.h),
          if (data.isEmpty)
            Text(
              'No data available',
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 12.sp,
                color: Colors.black54,
              ),
            )
          else
            ...data.entries.map((entry) {
              final value = entry.value;

              return Padding(
                padding: EdgeInsets.symmetric(vertical: 7.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry.key,
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.black54,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      value is Map || value is List
                          ? value.toString()
                          : value?.toString() ?? 'Not available',
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 12.sp,
                        height: 1.5,
                        color: Colorstheam.nobelblack,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class LessonVideoPlayer extends StatefulWidget {
  final List<String> videoUrls;
  const LessonVideoPlayer({super.key, required this.videoUrls});
  @override
  State<LessonVideoPlayer> createState() => _LessonVideoPlayerState();
}

class _LessonVideoPlayerState extends State<LessonVideoPlayer> {
  VideoPlayerController? _controller;
  static const List<int> _segmentDurationsMs = [540040, 540040, 540040, 545632];
  int _currentPart = 0;
  bool _isInitialized = false;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isAdvancing = false;
  bool _isSeeking = false;
  double? _dragPositionMs;
  bool _showControls = true;
  bool _isMuted = false;
  bool _isFullscreen = false;
  double _volume = 1.0;
  double _playbackSpeed = 1.0;
  Duration get _totalDuration {
    if (widget.videoUrls.length == 4) {
      return Duration(
        milliseconds: _segmentDurationsMs.fold<int>(
          0,
          (total, duration) => total + duration,
        ),
      );
    }
    if (widget.videoUrls.length == 1) {
      return _controller?.value.duration ?? Duration.zero;
    }
    return Duration.zero;
  }

  Duration get _elapsedBeforeCurrentPart {
    if (widget.videoUrls.length != 4) return Duration.zero;
    return Duration(
      milliseconds: _segmentDurationsMs
          .take(_currentPart)
          .fold<int>(0, (total, duration) => total + duration),
    );
  }

  Duration get _globalPosition {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return Duration.zero;
    }
    return _elapsedBeforeCurrentPart + controller.value.position;
  }

  @override
  void initState() {
    super.initState();
    _initializePart(0);
  }

  Future<void> _initializePart(
    int index, {
    bool autoplay = false,
    Duration initialPosition = Duration.zero,
  }) async {
    if (index < 0 || index >= widget.videoUrls.length) return;
    if (mounted) {
      setState(() {
        _currentPart = index;
        _isLoading = true;
        _isInitialized = false;
        _hasError = false;
      });
    }
    final previousController = _controller;
    previousController?.removeListener(_onVideoChanged);
    _controller = null;
    await previousController?.dispose();
    if (!mounted) return;
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.videoUrls[index]),
    );
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted || _controller != controller) return;
      await controller.setLooping(false);
      if (initialPosition > Duration.zero) {
        final safePosition = initialPosition < controller.value.duration
            ? initialPosition
            : controller.value.duration;
        await controller.seekTo(safePosition);
      }
      if (!mounted || _controller != controller) return;
      controller.addListener(_onVideoChanged);
      setState(() {
        _isInitialized = true;
        _isLoading = false;
      });
      if (autoplay) {
        await controller.play();
      }
    } catch (error) {
      debugPrint('LESSON VIDEO PART ${index + 1} ERROR: $error');
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  void _onVideoChanged() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final value = controller.value;
    if (value.hasError) {
      if (!_hasError) {
        setState(() => _hasError = true);
      }
      return;
    }
    if (value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration &&
        !_isAdvancing &&
        !_isSeeking) {
      _advanceToNextPart();
    }
    setState(() {});
  }

  Future<void> _togglePlayPause() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      if (controller.value.position >= controller.value.duration &&
          _currentPart == widget.videoUrls.length - 1) {
        await _seekToGlobalPosition(Duration.zero);
      }
      await _controller?.play();
    }

    if (mounted) setState(() => _showControls = true);
  }

  Future<void> _skipSeconds(int seconds) async {
    final target = _globalPosition + Duration(seconds: seconds);
    await _seekToGlobalPosition(target);
    if (mounted) setState(() => _showControls = true);
  }

  Future<void> _setVolume(double value) async {
    final safeVolume = value.clamp(0.0, 1.0).toDouble();
    _volume = safeVolume;
    _isMuted = safeVolume == 0;
    await _controller?.setVolume(safeVolume);
    if (mounted) setState(() {});
  }

  Future<void> _toggleMute() async {
    if (_isMuted) {
      await _setVolume(_volume == 0 ? 1.0 : _volume);
    } else {
      _volume = _volume == 0 ? 1.0 : _volume;
      _isMuted = true;
      await _controller?.setVolume(0);
      if (mounted) setState(() {});
    }
  }

  Future<void> _setPlaybackSpeed(double speed) async {
    _playbackSpeed = speed;
    await _controller?.setPlaybackSpeed(speed);
    if (mounted) setState(() {});
  }

  Future<void> _toggleFullscreen() async {
    if (_isFullscreen) return;

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    _isFullscreen = true;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _LessonFullscreenView(
          controller: controller,
          onClose: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );

    _isFullscreen = false;

    if (mounted) {
      setState(() {
        _showControls = true;
      });
    }
  }

  Future<void> _advanceToNextPart() async {
    if (_isAdvancing) return;
    _isAdvancing = true;
    try {
      final nextPart = _currentPart + 1;
      if (nextPart < widget.videoUrls.length) {
        await _initializePart(nextPart, autoplay: true);
      }
    } finally {
      _isAdvancing = false;
    }
  }

  Future<void> _seekToGlobalPosition(Duration target) async {
    final total = _totalDuration;
    if (total <= Duration.zero || widget.videoUrls.isEmpty) return;
    final targetMs = target.inMilliseconds
        .clamp(0, total.inMilliseconds)
        .toInt();
    final wasPlaying = _controller?.value.isPlaying ?? false;
    if (widget.videoUrls.length == 1) {
      await _controller?.seekTo(Duration(milliseconds: targetMs));
      return;
    }
    if (widget.videoUrls.length != 4) return;
    var remainingMs = targetMs;
    var targetPart = 0;
    for (var i = 0; i < _segmentDurationsMs.length; i++) {
      final durationMs = _segmentDurationsMs[i];
      if (remainingMs < durationMs || i == _segmentDurationsMs.length - 1) {
        targetPart = i;
        break;
      }
      remainingMs -= durationMs;
    }
    final localPosition = Duration(milliseconds: remainingMs);
    if (targetPart == _currentPart) {
      await _controller?.seekTo(localPosition);
      if (wasPlaying) await _controller?.play();
    } else {
      _isSeeking = true;
      try {
        await _initializePart(
          targetPart,
          autoplay: wasPlaying,
          initialPosition: localPosition,
        );
      } finally {
        _isSeeking = false;
      }
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _controller?.removeListener(_onVideoChanged);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_hasError) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(
          child: Text(
            'Unable to play this video. Please try again.',
            style: TextStyle(color: Colors.white),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (_isLoading || !_isInitialized || controller == null) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    final totalDuration = _totalDuration;
    final currentPosition = _dragPositionMs != null
        ? Duration(milliseconds: _dragPositionMs!.round())
        : _globalPosition;
    final maximumMs = totalDuration.inMilliseconds.toDouble();
    final progressMs = currentPosition.inMilliseconds
        .toDouble()
        .clamp(0.0, maximumMs > 0 ? maximumMs : 1.0)
        .toDouble();
    return ColoredBox(
      color: Colors.black,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _showControls = !_showControls);
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            ),
            if (_showControls) ...[
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.45),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.65),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () => _skipSeconds(-10),
                    color: Colors.white,
                    iconSize: 30,
                    icon: const Icon(Icons.replay_10_rounded),
                  ),
                  const SizedBox(width: 18),
                  IconButton(
                    onPressed: _togglePlayPause,
                    color: Colors.white,
                    iconSize: 56,
                    icon: Icon(
                      controller.value.isPlaying
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_fill_rounded,
                    ),
                  ),
                  const SizedBox(width: 18),
                  IconButton(
                    onPressed: () => _skipSeconds(10),
                    color: Colors.white,
                    iconSize: 30,
                    icon: const Icon(Icons.forward_10_rounded),
                  ),
                ],
              ),
              Positioned(
                top: 8,
                right: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PopupMenuButton<double>(
                      tooltip: 'Playback speed',
                      initialValue: _playbackSpeed,
                      color: const Color(0xFF222222),
                      onSelected: _setPlaybackSpeed,
                      itemBuilder: (context) =>
                          [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((speed) {
                            return PopupMenuItem<double>(
                              value: speed,
                              child: Text(
                                '${speed}x',
                                style: TextStyle(
                                  color: speed == _playbackSpeed
                                      ? const Color(0xFFD5C19D)
                                      : Colors.white,
                                  fontWeight: speed == _playbackSpeed
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            );
                          }).toList(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Text(
                          '${_playbackSpeed}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _toggleFullscreen,
                      color: Colors.white,
                      icon: Icon(
                        _isFullscreen
                            ? Icons.fullscreen_exit_rounded
                            : Icons.fullscreen_rounded,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 14,
                        ),
                      ),
                      child: Slider(
                        min: 0,
                        max: maximumMs > 0 ? maximumMs : 1,
                        value: progressMs,
                        activeColor: const Color(0xFFD5C19D),
                        inactiveColor: Colors.white.withValues(alpha: 0.35),
                        onChanged: (value) {
                          setState(() => _dragPositionMs = value);
                        },
                        onChangeEnd: (value) async {
                          setState(() => _dragPositionMs = null);
                          await _seekToGlobalPosition(
                            Duration(milliseconds: value.round()),
                          );
                        },
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          _formatDuration(currentPosition),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '/',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatDuration(totalDuration),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _toggleMute,
                          color: Colors.white,
                          iconSize: 20,
                          icon: Icon(
                            _isMuted || _volume == 0
                                ? Icons.volume_off_rounded
                                : _volume < 0.5
                                ? Icons.volume_down_rounded
                                : Icons.volume_up_rounded,
                          ),
                        ),
                        SizedBox(
                          width: 75,
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 2,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 5,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 10,
                              ),
                            ),
                            child: Slider(
                              min: 0,
                              max: 1,
                              value: _isMuted ? 0 : _volume,
                              activeColor: Colors.white,
                              inactiveColor: Colors.white.withValues(
                                alpha: 0.35,
                              ),
                              onChanged: _setVolume,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LessonFullscreenView extends StatefulWidget {
  final VideoPlayerController controller;
  final VoidCallback onClose;
  const _LessonFullscreenView({
    required this.controller,
    required this.onClose,
  });
  @override
  State<_LessonFullscreenView> createState() => _LessonFullscreenViewState();
}

class _LessonFullscreenViewState extends State<_LessonFullscreenView> {
  bool _showControls = true;
  bool _isMuted = false;
  double _volume = 1.0;
  double _speed = 1.0;
  String _format(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    final hours = duration.inHours;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.remainder(60).toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _seek(Duration position) async {
    final duration = widget.controller.value.duration;
    final target = Duration(
      milliseconds: position.inMilliseconds
          .clamp(0, duration.inMilliseconds)
          .toInt(),
    );
    await widget.controller.seekTo(target);
  }

  Future<void> _playPause() async {
    if (widget.controller.value.isPlaying) {
      await widget.controller.pause();
    } else {
      await widget.controller.play();
    }
    if (mounted) setState(() {});
  }

  Future<void> _setVolume(double value) async {
    _volume = value;
    _isMuted = value == 0;
    await widget.controller.setVolume(value);
    if (mounted) setState(() {});
  }

  Future<void> _toggleMute() async {
    if (_isMuted) {
      await _setVolume(_volume == 0 ? 1 : _volume);
    } else {
      _volume = _volume == 0 ? 1 : _volume;
      _isMuted = true;
      await widget.controller.setVolume(0);
      if (mounted) setState(() {});
    }
  }

  Future<void> _setSpeed(double value) async {
    _speed = value;
    await widget.controller.setPlaybackSpeed(value);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: widget.controller,
        builder: (context, value, child) {
          final duration = value.duration;
          final position = value.position;
          final max = duration.inMilliseconds.toDouble();
          final progress = position.inMilliseconds
              .toDouble()
              .clamp(0.0, max > 0 ? max : 1.0)
              .toDouble();
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() => _showControls = !_showControls);
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: AspectRatio(
                    aspectRatio: value.aspectRatio > 0
                        ? value.aspectRatio
                        : 16 / 9,
                    child: VideoPlayer(widget.controller),
                  ),
                ),
                if (_showControls) ...[
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.45),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.65),
                            ],
                            stops: const [0, 0.45, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 8,
                    right: 12,
                    child: IconButton(
                      onPressed: widget.onClose,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: () =>
                              _seek(position - const Duration(seconds: 10)),
                          icon: const Icon(
                            Icons.replay_10_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                        const SizedBox(width: 20),
                        IconButton(
                          onPressed: _playPause,
                          iconSize: 64,
                          icon: Icon(
                            value.isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_fill_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 20),
                        IconButton(
                          onPressed: () =>
                              _seek(position + const Duration(seconds: 10)),
                          icon: const Icon(
                            Icons.forward_10_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: MediaQuery.of(context).padding.bottom + 12,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Slider(
                          min: 0,
                          max: max > 0 ? max : 1,
                          value: progress,
                          activeColor: const Color(0xFFD5C19D),
                          inactiveColor: Colors.white38,
                          onChanged: (v) {
                            _seek(Duration(milliseconds: v.round()));
                          },
                        ),
                        Row(
                          children: [
                            Text(
                              '${_format(position)} / ${_format(duration)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: _toggleMute,
                              icon: Icon(
                                _isMuted
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(
                              width: 90,
                              child: Slider(
                                min: 0,
                                max: 1,
                                value: _isMuted ? 0 : _volume,
                                activeColor: Colors.white,
                                onChanged: _setVolume,
                              ),
                            ),
                            PopupMenuButton<double>(
                              initialValue: _speed,
                              color: const Color(0xFF222222),
                              onSelected: _setSpeed,
                              itemBuilder: (_) =>
                                  [0.5, 0.75, 1.0, 1.25, 1.5, 2.0].map((speed) {
                                    return PopupMenuItem(
                                      value: speed,
                                      child: Text(
                                        '${speed}x',
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Text(
                                  '${_speed}x',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
