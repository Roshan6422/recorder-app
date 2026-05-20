import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Renders a moving, speech-responsive audio waveform during active recording/calling.
class LiveWaveVisualizer extends StatefulWidget {
  final double amplitude;
  final bool isMuted;

  const LiveWaveVisualizer({
    super.key,
    required this.amplitude,
    this.isMuted = false,
  });

  @override
  State<LiveWaveVisualizer> createState() => _LiveWaveVisualizerState();
}

class _LiveWaveVisualizerState extends State<LiveWaveVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<double> _heightMultiplier = List.generate(24, (index) => 0.1);
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    )..addListener(() {
        setState(() {
          // Add some organic movement to the bars
          for (int i = 0; i < _heightMultiplier.length; i++) {
            if (widget.isMuted) {
              _heightMultiplier[i] = _heightMultiplier[i] * 0.7; // Decay to flat
            } else {
              // Target height is proportional to current amplitude
              final target = 0.05 + widget.amplitude * (0.3 + _random.nextDouble() * 0.7);
              // Interpolate for smooth animation
              _heightMultiplier[i] = _heightMultiplier[i] * 0.6 + target * 0.4;
            }
          }
        });
      });
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(_heightMultiplier.length, (index) {
          final height = 5.0 + (_heightMultiplier[index] * 70.0);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            width: 4,
            height: height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: widget.isMuted
                    ? [Colors.grey.shade800, Colors.grey.shade600]
                    : [
                        Colors.teal.shade400,
                        const Color(0xFF34D399),
                      ],
              ),
              borderRadius: BorderRadius.circular(2),
              boxShadow: widget.isMuted
                  ? []
                  : [
                      BoxShadow(
                        color: Colors.teal.withOpacity(0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
          );
        }),
      ),
    );
  }
}

/// Renders a SoundCloud-style audio waveform that highlights progress.
class PlaybackWaveVisualizer extends StatelessWidget {
  final String recordId;
  final Duration currentPosition;
  final Duration totalDuration;
  final double height;
  final ValueChanged<double>? onSeek;

  const PlaybackWaveVisualizer({
    super.key,
    required this.recordId,
    required this.currentPosition,
    required this.totalDuration,
    this.height = 40.0,
    this.onSeek,
  });

  // Generates a deterministic list of bar heights based on the record ID string
  List<double> _generateHeights(int count) {
    final List<double> heights = [];
    // Simple hash function of the record ID
    int hash = recordId.hashCode;
    final math.Random random = math.Random(hash);
    
    for (int i = 0; i < count; i++) {
      // Create a nice bell-curve-like waveform shape
      final progress = i / count;
      final bellFactor = math.sin(progress * math.pi); // Starts low, peaks in middle, goes low
      final randFactor = 0.3 + random.nextDouble() * 0.7;
      final val = (0.15 + 0.85 * bellFactor) * randFactor;
      heights.add(val.clamp(0.1, 1.0));
    }
    return heights;
  }

  @override
  Widget build(BuildContext context) {
    const int barCount = 45;
    final heights = _generateHeights(barCount);
    
    // Calculate current playback percentage
    double percentPlayed = 0.0;
    if (totalDuration.inMilliseconds > 0) {
      percentPlayed = currentPosition.inMilliseconds / totalDuration.inMilliseconds;
    }
    percentPlayed = percentPlayed.clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onHorizontalDragUpdate: onSeek == null
              ? null
              : (details) {
                  final box = context.findRenderObject() as RenderBox;
                  final localPos = box.globalToLocal(details.globalPosition);
                  final relativeX = localPos.dx / constraints.maxWidth;
                  onSeek!(relativeX.clamp(0.0, 1.0));
                },
          onTapDown: onSeek == null
              ? null
              : (details) {
                  final relativeX = details.localPosition.dx / constraints.maxWidth;
                  onSeek!(relativeX.clamp(0.0, 1.0));
                },
          child: Container(
            height: height,
            color: Colors.transparent, // Ensures tap region takes up full height
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(barCount, (index) {
                final barPercent = index / barCount;
                final isPlayed = barPercent <= percentPlayed;
                final barHeight = heights[index] * height;

                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    height: barHeight,
                    decoration: BoxDecoration(
                      gradient: isPlayed
                          ? LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.teal.shade500,
                                Colors.cyan.shade400,
                              ],
                            )
                          : null,
                      color: isPlayed ? null : Colors.grey.shade800,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }
}
