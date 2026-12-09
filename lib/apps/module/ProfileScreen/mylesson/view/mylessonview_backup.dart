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

  int _currentPart = 0;
  bool _isInitialized = false;
  bool _isLoading = true;
  bool _hasError = false;
  bool _isAdvancing = false;

  @override
  void initState() {
    super.initState();
    _initializePart(0);
  }

  Future<void> _initializePart(int index, {bool autoplay = false}) async {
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
      setState(() {
        _hasError = true;
      });
      return;
    }

    if (value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration &&
        !_isAdvancing) {
      _advanceToNextPart();
    }

    setState(() {});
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
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            ),
          ),
          IconButton(
            iconSize: 48,
            color: Colors.white,
            onPressed: () async {
              if (controller.value.isPlaying) {
                await controller.pause();
              } else {
                if (controller.value.position >= controller.value.duration &&
                    _currentPart == widget.videoUrls.length - 1) {
                  await controller.seekTo(Duration.zero);
                }

                await controller.play();
              }

              if (mounted) setState(() {});
            },
            icon: Icon(
              controller.value.isPlaying
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_fill,
            ),
          ),
        ],
      ),
    );
  }
}
