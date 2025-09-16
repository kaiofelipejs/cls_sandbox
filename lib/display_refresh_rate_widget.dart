import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class DisplayRefreshRateWidget extends StatelessWidget {
  const DisplayRefreshRateWidget({super.key});

  double getDisplayRefreshRate() {
    final display = SchedulerBinding.instance.platformDispatcher.displays.first;
    return display.refreshRate;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(8),
      margin: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Display Refresh Rate: ${getDisplayRefreshRate().toStringAsFixed(1)} Hz',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}