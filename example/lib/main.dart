import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_compass_plus/flutter_compass_plus.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const CompassExampleApp());

class CompassExampleApp extends StatelessWidget {
  const CompassExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'flutter_compass_plus',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const CompassPage(),
    );
  }
}

class CompassPage extends StatefulWidget {
  const CompassPage({super.key});

  @override
  State<CompassPage> createState() => _CompassPageState();
}

class _CompassPageState extends State<CompassPage> {
  bool? _available;
  bool _slow = false;
  CompassEvent? _lastRead;
  DateTime? _lastReadAt;

  @override
  void initState() {
    super.initState();
    FlutterCompass.isAvailable().then((value) {
      if (mounted) setState(() => _available = value);
    });
  }

  Future<void> _toggleRate(bool slow) async {
    await FlutterCompass.setUpdateInterval(
      Duration(milliseconds: slow ? 500 : 32),
    );
    setState(() => _slow = slow);
  }

  Future<void> _readOnce() async {
    final event = await FlutterCompass.events!.first;
    setState(() {
      _lastRead = event;
      _lastReadAt = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('flutter_compass_plus')),
      body: switch (_available) {
        null => const Center(child: CircularProgressIndicator()),
        false => const Center(child: Text('This device has no compass.')),
        true => Column(
          children: [
            SwitchListTile(
              title: const Text('Slow updates (every 500 ms)'),
              value: _slow,
              onChanged: _toggleRate,
            ),
            ListTile(
              title: const Text('Read once'),
              subtitle: Text(
                _lastRead == null
                    ? 'Tap to read a single value'
                    : '${_lastRead!.heading?.toStringAsFixed(1)}° at '
                          '${_lastReadAt!.toIso8601String().substring(11, 19)}',
              ),
              trailing: const Icon(Icons.touch_app),
              onTap: _readOnce,
            ),
            const Expanded(child: _LiveCompass()),
          ],
        ),
      },
    );
  }
}

class _LiveCompass extends StatelessWidget {
  const _LiveCompass();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CompassEvent>(
      stream: FlutterCompass.events,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error reading heading: ${snapshot.error}'),
          );
        }
        final event = snapshot.data;
        if (event == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final heading = event.heading;
        if (heading == null) {
          return const Center(child: Text('This device has no compass.'));
        }
        final text = Theme.of(context).textTheme;
        return Column(
          children: [
            if (event.needsCalibration)
              const MaterialBanner(
                content: Text(
                  'Compass needs calibrating. Move your phone in a figure eight.',
                ),
                leading: Icon(Icons.warning_amber),
                actions: [SizedBox.shrink()],
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    '${heading.toStringAsFixed(0)}°',
                    style: text.displayMedium,
                  ),
                  Text(
                    'Camera: ${event.headingForCameraMode?.toStringAsFixed(0)}°'
                    '   Accuracy: '
                    '${event.accuracy == null ? 'unknown' : '±${event.accuracy!.toStringAsFixed(0)}°'}',
                    style: text.bodyMedium,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Transform.rotate(
                  angle: -heading * math.pi / 180,
                  child: ClipOval(child: Image.asset('assets/compass.jpg')),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
