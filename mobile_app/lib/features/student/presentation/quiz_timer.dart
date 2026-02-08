import 'dart:async';
import 'package:flutter/material.dart';

class QuizTimer extends StatefulWidget {
  final int durationMinutes;
  final String? startTime;
  final VoidCallback onTimeUp;
  final Duration? remainingOverride;

  const QuizTimer({
    super.key,
    required this.durationMinutes,
    this.startTime,
    required this.onTimeUp,
    this.remainingOverride,
  });

  @override
  State<QuizTimer> createState() => _QuizTimerState();
}

class _QuizTimerState extends State<QuizTimer> {
  late Timer _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _calculateRemainingTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _calculateRemainingTime() {
    if (widget.startTime == null) {
      _remaining = Duration(minutes: widget.durationMinutes);
      return;
    }

    final start = DateTime.parse(widget.startTime!);
    final end = start.add(Duration(minutes: widget.durationMinutes));
    final now = DateTime.now();
    _remaining = end.difference(now);
    if (_remaining.isNegative) _remaining = Duration.zero;
  }

  void _tick() {
    if (_remaining.inSeconds <= 0) {
      _remaining = Duration.zero; // Ensure it's exactly zero
      _timer.cancel();
      widget.onTimeUp();
    } else {
      if (mounted) {
        setState(() {
          _remaining -= const Duration(seconds: 1);
          if (_remaining.isNegative) _remaining = Duration.zero;
        });
      }
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.remainingOverride ?? _remaining;
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    final isLowTime = duration.inMinutes < 5;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isLowTime ? Colors.red.withValues(alpha: 0.1) : Colors.white24,
        shape: BoxShape.circle,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: CircularProgressIndicator(
              value: _remaining.inSeconds / (widget.durationMinutes * 60),
              strokeWidth: 4,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(
                isLowTime ? Colors.redAccent : Colors.white,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                minutes,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  height: 1,
                ),
              ),
              Text(
                seconds,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  height: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
