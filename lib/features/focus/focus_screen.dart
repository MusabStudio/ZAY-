import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class FocusScreen extends StatefulWidget {
  final String taskTitle;
  final int defaultMinutes;

  const FocusScreen({
    super.key,
    required this.taskTitle,
    this.defaultMinutes = 25,
  });

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  int _remainingSeconds;
  bool _isRunning = false;
  bool _isEnding = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  int get _totalSeconds => widget.defaultMinutes * 60;

  _FocusScreenState() : _remainingSeconds = 25 * 60;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.defaultMinutes * 60;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _startTimer();
    _enableDnd();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _disableDnd();
    super.dispose();
  }

  Future<void> _enableDnd() async {
    final plugin = FlutterLocalNotificationsPlugin();
    try {
      await plugin.cancelAll();
    } catch (_) {}
  }

  Future<void> _disableDnd() async {}

  void _startTimer() {
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
        setState(() => _isRunning = false);
        _showCompleteDialog();
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() => _isRunning = false);
  }

  void _resumeTimer() {
    _startTimer();
  }

  void _endSession() {
    _timer?.cancel();
    setState(() => _isEnding = true);
    Navigator.pop(context, _totalSeconds - _remainingSeconds);
  }

  void _showCompleteDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Session Complete! 🎉'),
        content: Text('Great focus on "${widget.taskTitle}"'),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context, _totalSeconds);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    final progress = _totalSeconds > 0
        ? (_totalSeconds - _remainingSeconds) / _totalSeconds
        : 0.0;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0D1A),
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(colorScheme),
              const Spacer(),
              _buildTimerDisplay(colorScheme, minutes, seconds, progress),
              const SizedBox(height: 24),
              Text(
                widget.taskTitle,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              _buildControls(colorScheme),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          const Text(
            'FOCUS MODE',
            style: TextStyle(
              color: Colors.white38,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 2,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.block, size: 14, color: Colors.green),
                SizedBox(width: 4),
                Text('Distractions blocked',
                    style: TextStyle(color: Colors.green, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerDisplay(
    ColorScheme colorScheme,
    int minutes,
    int seconds,
    double progress,
  ) {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (context, child) {
        return Transform.scale(
          scale: _isRunning ? _pulseAnim.value : 1.0,
          child: child,
        );
      },
      child: Column(
        children: [
          SizedBox(
            width: 260,
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  valueColor: AlwaysStoppedAnimation(colorScheme.primary),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 64,
                        fontWeight: FontWeight.w200,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isRunning ? 'FOCUSING' : 'PAUSED',
                      style: TextStyle(
                        color: _isRunning ? Colors.white38 : Colors.orange,
                        fontSize: 12,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(ColorScheme colorScheme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.stop, color: Colors.redAccent, size: 32),
          onPressed: _isEnding ? null : _endSession,
          tooltip: 'End session',
          style: IconButton.styleFrom(
            backgroundColor: Colors.red.withValues(alpha: 0.15),
            padding: const EdgeInsets.all(16),
          ),
        ),
        const SizedBox(width: 32),
        IconButton(
          icon: Icon(
            _isRunning ? Icons.pause : Icons.play_arrow,
            color: Colors.white,
            size: 40,
          ),
          onPressed: _isEnding
              ? null
              : () {
                  if (_isRunning) {
                    _pauseTimer();
                  } else {
                    _resumeTimer();
                  }
                },
          style: IconButton.styleFrom(
            backgroundColor: colorScheme.primary,
            padding: const EdgeInsets.all(20),
          ),
        ),
        const SizedBox(width: 32),
        const Opacity(
          opacity: 0,
          child: Icon(Icons.stop, size: 32),
        ),
      ],
    );
  }
}
