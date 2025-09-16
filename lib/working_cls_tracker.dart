import 'package:flutter/material.dart';

// Custom notification for layout changes
class LayoutShiftNotification extends Notification {
  final String widgetId;
  final Offset oldPosition;
  final Offset newPosition;
  final Size size;

  LayoutShiftNotification({
    required this.widgetId,
    required this.oldPosition,
    required this.newPosition,
    required this.size,
  });
}

// Widget that detects its own layout changes using LayoutBuilder
class LayoutShiftDetector extends StatefulWidget {
  final Widget child;
  final String id;

  const LayoutShiftDetector({
    super.key,
    required this.child,
    required this.id,
  });

  @override
  State<LayoutShiftDetector> createState() => _LayoutShiftDetectorState();
}

class _LayoutShiftDetectorState extends State<LayoutShiftDetector> {
  final GlobalKey _key = GlobalKey();
  Offset? _lastPosition;
  bool _initialized = false;

  void _checkPosition() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final RenderBox? renderBox = _key.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox?.hasSize == true && renderBox!.attached) {
        final currentPosition = renderBox.localToGlobal(Offset.zero);
        final currentSize = renderBox.size;

        if (_initialized && _lastPosition != null) {
          final distance = (currentPosition - _lastPosition!).distance;
          
          // Detect significant movement
          if (distance > 0.5) {
            // Dispatch notification up the tree
            LayoutShiftNotification(
              widgetId: widget.id,
              oldPosition: _lastPosition!,
              newPosition: currentPosition,
              size: currentSize,
            ).dispatch(context);
          }
        }

        _lastPosition = currentPosition;
        _initialized = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Check position after every build
    _checkPosition();

    return Container(
      key: _key,
      child: widget.child,
    );
  }
}

// Main CLS tracker that listens for shift notifications
class WorkingCLSTracker extends StatefulWidget {
  final Widget child;
  final Function(double cumulativeScore, List<LayoutShiftData> shifts)? onComplete;
  final Duration trackingDuration;

  const WorkingCLSTracker({
    super.key,
    required this.child,
    this.onComplete,
    this.trackingDuration = const Duration(seconds: 5),
  });

  @override
  State<WorkingCLSTracker> createState() => _WorkingCLSTrackerState();
}

class _WorkingCLSTrackerState extends State<WorkingCLSTracker> {
  final List<LayoutShiftData> _shifts = [];
  double _cumulativeScore = 0.0;
  bool _isTracking = true;
  int _ignoreInitialFrames = 3;

  @override
  void initState() {
    super.initState();

    // Stop tracking after duration
    Future.delayed(widget.trackingDuration, () {
      if (mounted) {
        _stopTracking();
      }
    });
  }

  void _stopTracking() {
    setState(() => _isTracking = false);
    widget.onComplete?.call(_cumulativeScore, _shifts);

    debugPrint('');
    debugPrint('🎯 CLS TRACKING RESULTS 🎯');
    debugPrint('════════════════════════════');
    debugPrint('Final CLS Score: ${_cumulativeScore.toStringAsFixed(4)}');
    debugPrint('Total shifts detected: ${_shifts.length}');
    
    for (int i = 0; i < _shifts.length; i++) {
      final shift = _shifts[i];
      debugPrint('');
      debugPrint('Shift ${i + 1}: "${shift.widgetId}"');
      debugPrint('  Distance: ${shift.distance.toStringAsFixed(2)}px');
      debugPrint('  Score: ${shift.score.toStringAsFixed(4)}');
    }
    debugPrint('════════════════════════════');
  }

  bool onLayoutShift(LayoutShiftNotification notification) {
    if (!_isTracking) return false;

    // Ignore initial layout stabilization
    if (_ignoreInitialFrames > 0) {
      _ignoreInitialFrames--;
      debugPrint('Ignoring initial shift in "${notification.widgetId}" ($_ignoreInitialFrames left)');
      return false;
    }

    final distance = (notification.newPosition - notification.oldPosition).distance;
    
    if (distance > 0.5) { // Only track significant shifts
      final viewportSize = MediaQuery.of(context).size;
      
      // Calculate impact fraction
      final elementArea = notification.size.width * notification.size.height;
      final viewportArea = viewportSize.width * viewportSize.height;
      final impactFraction = elementArea / viewportArea;
      
      // Calculate distance fraction
      final distanceFraction = distance / viewportSize.height;
      
      // CLS score
      final score = impactFraction * distanceFraction;
      
      if (score > 0.001) {
        final shiftData = LayoutShiftData(
          widgetId: notification.widgetId,
          oldPosition: notification.oldPosition,
          newPosition: notification.newPosition,
          size: notification.size,
          distance: distance,
          score: score,
        );

        setState(() {
          _shifts.add(shiftData);
          _cumulativeScore += score;
        });

        debugPrint('');
        debugPrint('🔴 LAYOUT SHIFT DETECTED!');
        debugPrint('Widget: "${notification.widgetId}"');
        debugPrint('Moved ${distance.toStringAsFixed(2)} pixels');
        debugPrint('Score: ${score.toStringAsFixed(4)}');
        debugPrint('Total CLS: ${_cumulativeScore.toStringAsFixed(4)}');
      }
    }

    return true; // Consume the notification
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<LayoutShiftNotification>(
      onNotification: onLayoutShift,
      child: widget.child,
    );
  }
}

// Data class for shift information
class LayoutShiftData {
  final String widgetId;
  final Offset oldPosition;
  final Offset newPosition;
  final Size size;
  final double distance;
  final double score;

  LayoutShiftData({
    required this.widgetId,
    required this.oldPosition,
    required this.newPosition,
    required this.size,
    required this.distance,
    required this.score,
  });
}

// Helper function to wrap widgets with shift detection
Widget trackLayoutShifts(Widget child, String id) {
  return LayoutShiftDetector(
    id: id,
    child: child,
  );
}