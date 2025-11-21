import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 设置全屏和状态栏
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  
  // 锁定竖屏
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  
  // 打印设备刷新率
  final display = SchedulerBinding.instance.platformDispatcher.displays.first;
  print('🚀 设备支持刷新率: ${display.refreshRate}Hz');
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '米图',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        primarySwatch: Colors.blue,
      ),
      home: const VideoFeedPage(),
    );
  }
}

class VideoFeedPage extends StatefulWidget {
  const VideoFeedPage({super.key});

  @override
  State<VideoFeedPage> createState() => _VideoFeedPageState();
}

class _VideoFeedPageState extends State<VideoFeedPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  double _refreshRate = 60.0;
  int _frameCount = 0;
  DateTime _lastTime = DateTime.now();
  double _actualFps = 0.0;
  bool _showFps = true;

  @override
  void initState() {
    super.initState();
    _getRefreshRate();
    _startFpsCounter();
  }

  void _getRefreshRate() {
    final display = SchedulerBinding.instance.platformDispatcher.displays.first;
    setState(() {
      _refreshRate = display.refreshRate;
    });
  }

  void _startFpsCounter() {
    SchedulerBinding.instance.addPostFrameCallback(_onFrame);
  }

  void _onFrame(Duration timestamp) {
    if (!mounted) return;
    
    _frameCount++;
    final now = DateTime.now();
    final diff = now.difference(_lastTime).inMilliseconds;

    if (diff >= 1000) {
      if (mounted) {
        setState(() {
          _actualFps = _frameCount * 1000 / diff;
        });
      }
      _frameCount = 0;
      _lastTime = now;
    }

    SchedulerBinding.instance.addPostFrameCallback(_onFrame);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemCount: 20,
            itemBuilder: (context, index) {
              return VideoItemDemo(
                index: index,
                isActive: index == _currentPage,
              );
            },
          ),

          // FPS显示器
          if (_showFps)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              right: 16,
              child: GestureDetector(
                onTap: () => setState(() => _showFps = !_showFps),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _actualFps >= _refreshRate * 0.9
                          ? Colors.green
                          : Colors.orange,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '🎮 设备: ${_refreshRate.toInt()}Hz',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '⚡ 实际: ${_actualFps.toStringAsFixed(1)}fps',
                        style: TextStyle(
                          color: _actualFps >= _refreshRate * 0.9
                              ? Colors.greenAccent
                              : Colors.orangeAccent,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}

class VideoItemDemo extends StatefulWidget {
  final int index;
  final bool isActive;

  const VideoItemDemo({
    super.key,
    required this.index,
    required this.isActive,
  });

  @override
  State<VideoItemDemo> createState() => _VideoItemDemoState();
}

class _VideoItemDemoState extends State<VideoItemDemo>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.blue,
      Colors.purple,
      Colors.pink,
      Colors.red,
      Colors.orange,
      Colors.teal,
    ];
    
    return GestureDetector(
      onTap: () {
        setState(() {
          _isPaused = !_isPaused;
          if (_isPaused) {
            _controller.stop();
          } else {
            _controller.repeat();
          }
        });
      },
      child: Container(
        color: colors[widget.index % colors.length].withOpacity(0.3),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 背景动画渐变
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors[widget.index % colors.length],
                        colors[(widget.index + 1) % colors.length],
                      ],
                      stops: [
                        _controller.value,
                        (_controller.value + 0.5) % 1.0,
                      ],
                    ),
                  ),
                );
              },
            ),

            // 右侧操作栏
            Positioned(
              right: 12,
              bottom: 120,
              child: Column(
                children: [
                  _buildActionButton(
                    Icons.favorite_border,
                    '${(widget.index + 1) * 1200}',
                  ),
                  const SizedBox(height: 24),
                  _buildActionButton(
                    Icons.comment_outlined,
                    '${(widget.index + 1) * 89}',
                  ),
                  const SizedBox(height: 24),
                  _buildActionButton(Icons.share, '分享'),
                ],
              ),
            ),

            // 底部信息
            Positioned(
              left: 16,
              bottom: 120,
              right: 80,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.grey,
                        child: Text('${widget.index + 1}'),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '用户${widget.index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(
                              color: Colors.black54,
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          '关注',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '这是第${widget.index + 1}个视频 #原生120fps #超流畅 #Flutter',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Icon(Icons.music_note, color: Colors.white, size: 16),
                      SizedBox(width: 6),
                      Text(
                        '♪ 原创音乐',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // 暂停图标
            if (_isPaused)
              Center(
                child: Icon(
                  Icons.play_arrow,
                  size: 80,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),

            // 页面指示器
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${widget.index + 1} / 20',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            shadows: [
              Shadow(
                color: Colors.black54,
                blurRadius: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
