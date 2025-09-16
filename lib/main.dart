import 'package:flutter/material.dart';
import 'working_cls_tracker.dart';
import 'display_refresh_rate_widget.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CLS Tracker Demo',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const CLSDemoScreen(),
    );
  }
}

class CLSDemoScreen extends StatefulWidget {
  const CLSDemoScreen({super.key});

  @override
  State<CLSDemoScreen> createState() => _CLSDemoScreenState();
}

class _CLSDemoScreenState extends State<CLSDemoScreen> {
  double? _finalCLS;
  List<double>? _allShifts;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('CLS Tracking Demo')),
      body: Column(
        children: [
          DisplayRefreshRateWidget(),
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.blue.shade100,
            child: Column(
              children: [
                Text(
                  _finalCLS == null
                      ? 'Tracking layout shifts for 5 seconds...'
                      : 'Tracking complete!',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                if (_finalCLS != null) ...[
                  SizedBox(height: 8),
                  Text('Final CLS Score: ${_finalCLS!.toStringAsFixed(4)}'),
                  Text('Total shifts detected: ${_allShifts!.length}'),
                ],
              ],
            ),
          ),
          Expanded(
            child: WorkingCLSTracker(
              trackingDuration: Duration(seconds: 5),
              onComplete: (cumulative, shifts) {
                setState(() {
                  _finalCLS = cumulative;
                  _allShifts = shifts.map((s) => s.score).toList();
                });
              },
              child: const LayoutShiftExample(),
            ),
          ),
        ],
      ),
    );
  }
}

// Example widget that causes layout shifts
class LayoutShiftExample extends StatefulWidget {
  const LayoutShiftExample({super.key});

  @override
  State<LayoutShiftExample> createState() => _LayoutShiftExampleState();
}

class _LayoutShiftExampleState extends State<LayoutShiftExample> {
  bool _showDelayedContent = false;
  double _containerHeight = 100;
  double _randomPadding = 0;

  @override
  void initState() {
    super.initState();

    // Simulate delayed content loading
    Future.delayed(Duration(milliseconds: 1000), () {
      if (mounted) {
        debugPrint('🟡 Adding delayed content now!');
        setState(() => _showDelayedContent = true);
      }
    });

    // Simulate dynamic height changes
    Future.delayed(Duration(milliseconds: 2000), () {
      if (mounted) {
        debugPrint('🟡 Changing container height!');
        setState(() => _containerHeight = 200);
      }
    });

    // Simulate random layout changes
    Future.delayed(Duration(milliseconds: 3000), () {
      if (mounted) {
        debugPrint('🟡 Adding padding shift!');
        setState(() => _randomPadding = 50);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        // Static content - track it to see if it gets pushed
        trackLayoutShifts(
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('This is static content that should get pushed down'),
            ),
          ),
          'static-content',
        ),

        SizedBox(height: 16),

        // Content that appears later (causes shift)
        if (_showDelayedContent)
          trackLayoutShifts(
            Card(
              color: Colors.orange.shade100,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delayed Content',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('This appeared after 1000ms and caused a layout shift!'),
                  ],
                ),
              ),
            ),
            'delayed-content',
          ),

        SizedBox(height: 16),

        // Content with changing height - track everything that could be affected
        trackLayoutShifts(
          AnimatedContainer(
            duration: Duration(milliseconds: 300),
            height: _containerHeight,
            color: Colors.green.shade100,
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dynamic Height Container',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('This container changes height after 2s'),
              ],
            ),
          ),
          'dynamic-height',
        ),

        SizedBox(height: 16),

        // Content with changing padding
        trackLayoutShifts(
          AnimatedPadding(
            duration: Duration(milliseconds: 300),
            padding: EdgeInsets.only(left: _randomPadding),
            child: Card(
              color: Colors.purple.shade100,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('This shifts horizontally after 3s'),
              ),
            ),
          ),
          'shifting-padding',
        ),

        SizedBox(height: 16),

        // More content to scroll - these should get pushed down
        ...List.generate(
          5,
          (index) => trackLayoutShifts(
            Card(
              margin: EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('Item ${index + 1}'),
                subtitle: Text('Static list item that may get pushed'),
              ),
            ),
            'list-item-$index',
          ),
        ),
      ],
    );
  }
}

