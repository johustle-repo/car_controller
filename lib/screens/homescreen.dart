// lib/screens/home_screen.dart
import 'dart:async';
import 'package:car_controller/screens/drawer-screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // ---- Controller ----
  final c = RoverController.instance;

  // ---- Targets from UI (Direct Control) ----
  double throttle = 0; // -100..100
  double steer = 0;    // -100..100

  // ---- State Tracking ----
  double _lastSentThrottle = 0;
  double _lastSentSteer = 0;

  // ---- UI helpers ----
  int nudge = 5;
  bool _mowerBusy = false;
  String _lastSeenText = '—';
  Duration _latency = Duration.zero;

  // ---- Streams from controller ----
  late final Stream<DatabaseEvent> echoStream       = c.echo$;
  late final Stream<DatabaseEvent> presenceStream   = c.presence$;
  late final Stream<DatabaseEvent> rainStream       = c.rain$;
  late final Stream<DatabaseEvent> mowerStream      = c.mower$;

  // ---- Update loop ----
  final Duration _tick = const Duration(milliseconds: 100); // 10 Hz send rate
  Timer? _loopTimer;
  bool _sendingNow = false;

  @override
  void initState() {
    super.initState();
    _startLoop();
  }

  @override
  void dispose() {
    _loopTimer?.cancel();
    super.dispose();
  }

  // ---------- Send Loop ----------
  void _startLoop() {
    _loopTimer?.cancel();
    _loopTimer = Timer.periodic(_tick, (_) => _tickUpdate());
  }

  void _tickUpdate() {
    // Only send if values changed significantly
    if (throttle != _lastSentThrottle || steer != _lastSentSteer) {
      _sendOut();
    }
  }

  Future<void> _sendOut() async {
    if (_sendingNow) return;
    _sendingNow = true;
    final sw = Stopwatch()..start();
    try {
      // Send manual command
      await c.send(throttle: throttle, steer: steer);
      _lastSentThrottle = throttle;
      _lastSentSteer = steer;
    } finally {
      sw.stop();
      _sendingNow = false;
      if (mounted) setState(() => _latency = sw.elapsed);
    }
  }

  // ---------- Actions ----------
  void _quick(double t, double s) {
    setState(() { throttle = t; steer = s; });
    _sendOut(); // Immediate trigger for buttons
  }

  void _nudgeThrottle(int d) {
    setState(() => throttle = (throttle + d).clamp(-100, 100));
  }

  void _nudgeSteer(int d) {
    setState(() => steer = (steer + d).clamp(-100, 100));
  }

  Future<void> _estop() async {
    // Zero out UI immediately
    setState(() { throttle = 0; steer = 0; });
    // Send E-Stop command and flag
    await c.estop();
    if(mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('EMERGENCY STOP ACTIVATED'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _clearEstop() async {
    await c.clearEstop();
    if(mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('E-Stop Flag Cleared. Resuming Manual Control.')),
      );
    }
  }

  // ---------- UI Components ----------
  PreferredSizeWidget _appBar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppBar(
      title: const Text('Rover Manual', style: TextStyle(color: Colors.white)),
      backgroundColor: const Color(0xFF123500),
      iconTheme: const IconThemeData(color: Colors.white),
      elevation: 0,
      actions: [
        IconButton(
          tooltip: 'Resume / Clear E-Stop',
          onPressed: _clearEstop,
          icon: const Icon(Icons.play_circle_outline),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8, left: 8),
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              foregroundColor: cs.onError,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
            onPressed: _estop,
            child: const Text('E-STOP'),
          ),
        ),
        IconButton(
          tooltip: 'Sign out',
          onPressed: () async => FirebaseAuth.instance.signOut(),
          icon: const Icon(Icons.logout),
        ),
      ],
    );
  }

  Widget _presenceDot() {
    final cs = Theme.of(context).colorScheme;
    return StreamBuilder<DatabaseEvent>(
      stream: presenceStream,
      builder: (context, snap) {
        String label = 'Offline';
        Color dot = cs.error;
        if (snap.hasData && snap.data!.snapshot.value is Map) {
          final m = (snap.data!.snapshot.value as Map);
          final last = (m['lastSeen'] ?? 0) as int;
          _lastSeenText = DateTime.fromMillisecondsSinceEpoch(last).toLocal().toString();
          final now = DateTime.now().millisecondsSinceEpoch;
          final age = now - last;
          if (age < 10 * 1000) { label = 'Online'; dot = Colors.green; }
          else { label = 'Idle'; dot = Colors.orange; }
        }
        return Tooltip(
          message: 'Last seen: $_lastSeenText • Latency: ${_latency.inMilliseconds} ms',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
        );
      },
    );
  }

  Widget _rainChip() {
    final cs = Theme.of(context).colorScheme;
    return StreamBuilder<DatabaseEvent>(
      stream: rainStream,
      builder: (context, snap) {
        bool wet = false;
        if (snap.hasData) {
          final v = snap.data!.snapshot.value;
          if (v is bool) wet = v;
          if (v is Map && v['wet'] is bool) wet = v['wet'] as bool;
        }
        final bg = wet ? cs.errorContainer : cs.primaryContainer;
        final fg = wet ? cs.onErrorContainer : cs.onPrimaryContainer;
        return Chip(
          avatar: Icon(wet ? Icons.umbrella : Icons.wb_sunny_outlined, size: 18, color: fg),
          label: Text(wet ? 'Rain' : 'Dry', style: TextStyle(color: fg)),
          backgroundColor: bg,
          visualDensity: VisualDensity.compact,
        );
      },
    );
  }

  Widget _mowerChip() {
    final cs = Theme.of(context).colorScheme;
    return StreamBuilder<DatabaseEvent>(
      stream: mowerStream,
      builder: (context, snap) {
        bool on = false;
        if (snap.hasData) {
          final v = snap.data!.snapshot.value;
          if (v is bool) on = v;
          if (v is Map && v['on'] is bool) on = v['on'] as bool;
        }
        final bg = on ? cs.tertiaryContainer : cs.surfaceContainerHigh;
        final fg = on ? cs.onTertiaryContainer : cs.onSurfaceVariant;
        return Chip(
          avatar: Icon(on ? Icons.grass : Icons.grass_outlined, size: 18, color: fg),
          label: Text(on ? 'Mower ON' : 'Mower OFF', style: TextStyle(color: fg)),
          backgroundColor: bg,
          visualDensity: VisualDensity.compact,
        );
      },
    );
  }

  Widget _headerCard() {
    final user = FirebaseAuth.instance.currentUser;
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 2,
      color: cs.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.sports_esports_outlined, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Manual Controller',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  Text(user?.email ?? 'Guest',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Wrap(
                spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center,
                children: [_rainChip(), _mowerChip(), _presenceDot()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sliderCard({
    required String title,
    required double value,
    required void Function(double) onChanged,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 2, color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('$title (${value.round()})', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(children: [
            IconButton(tooltip: '-$nudge', onPressed: onMinus,
                icon: const Icon(Icons.remove_circle_outline)),
            Expanded(
              child: Slider(
                value: value, min: -100, max: 100, divisions: 200,
                label: value.round().toString(),
                onChanged: (v) => setState(() => onChanged(v)),
              ),
            ),
            IconButton(tooltip: '+$nudge', onPressed: onPlus,
                icon: const Icon(Icons.add_circle_outline)),
          ]),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text('−100'), Text('0'), Text('100')],
          ),
        ]),
      ),
    );
  }

  Widget _quickPadCard() {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 2, color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Text('Quick Directions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          SizedBox(
            width: 220,
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _circleBtn(Icons.arrow_upward, () => _quick(80, 0)),
              ]),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _circleBtn(Icons.arrow_back, () => _quick(0, -80)),
                _circleBtn(Icons.radio_button_checked, () => _quick(0, 0),
                    label: "Idle", color: cs.secondaryContainer),
                _circleBtn(Icons.arrow_forward, () => _quick(0, 80)),
              ]),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _circleBtn(Icons.arrow_downward, () => _quick(-80, 0)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap, {String? label, Color? color}) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Column(children: [
        Ink(
          decoration: ShapeDecoration(color: color ?? cs.primaryContainer, shape: const CircleBorder()),
          child: IconButton(onPressed: onTap, icon: Icon(icon, color: cs.onPrimaryContainer)),
        ),
        if (label != null) Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(label, style: const TextStyle(fontSize: 12)),
        ),
      ]),
    );
  }

  Widget _telemetryCard() {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 2, color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: StreamBuilder<DatabaseEvent>(
          stream: echoStream,
          builder: (context, snap) {
            final data = snap.data?.snapshot.value;
            String throttleTxt = '--', steerTxt = '--', tsTxt = '—';
            bool ack = false;
            if (data is Map) {
              throttleTxt = '${data['throttle']}';
              steerTxt = '${data['steer']}';
              tsTxt = '${data['ts']}';
              ack = (data['ack'] ?? true) == true;
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Rover Echo (Feedback)', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.data_object, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text('T: $throttleTxt   •   S: $steerTxt')),
                const SizedBox(width: 8),
                Chip(
                  label: Text(ack ? 'ACK' : 'PENDING'),
                  backgroundColor: ack ? cs.primaryContainer : cs.secondaryContainer,
                  labelStyle: TextStyle(
                    color: ack ? cs.onPrimaryContainer : cs.onSecondaryContainer,
                  ),
                ),
              ]),
              const SizedBox(height: 4),
              Text('TS: $tsTxt', style: TextStyle(color: cs.onSurfaceVariant)),
            ]);
          },
        ),
      ),
    );
  }

  Widget _mowerControlCard() {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 2, color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<DatabaseEvent>(
          stream: mowerStream,
          builder: (context, snap) {
            bool on = false;
            if (snap.hasData) {
              final v = snap.data!.snapshot.value;
              if (v is bool) on = v;
              if (v is Map && v['on'] is bool) on = v['on'] as bool;
            }
            return Row(children: [
              Icon(on ? Icons.grass : Icons.grass_outlined,
                  color: on ? Theme.of(context).colorScheme.tertiary : cs.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Mower Machine', style: TextStyle(fontWeight: FontWeight.w700)),
                  Text(on ? 'Running' : 'Stopped', style: TextStyle(color: cs.onSurfaceVariant)),
                ]),
              ),
              Switch.adaptive(
                value: on,
                onChanged: _mowerBusy ? null : (v) async {
                  if (v) {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Enable Mower?'),
                        content: const Text('Confirm blades ON. Ensure area is clear.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enable')),
                        ],
                      ),
                    );
                    if (ok != true) return;
                  }
                  setState(() => _mowerBusy = true);
                  try { await c.setMower(v); } finally {
                    if (mounted) setState(() => _mowerBusy = false);
                  }
                },
              ),
            ]);
          },
        ),
      ),
    );
  }

  // ---------- Build ----------
  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(builder: (context, orientation) {
      return LayoutBuilder(builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720 || orientation == Orientation.landscape;

        final leftColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _headerCard(),
            const SizedBox(height: 12),
            _sliderCard(
              title: 'Throttle',
              value: throttle,
              onChanged: (v) => throttle = v,
              onMinus: () => _nudgeThrottle(-nudge),
              onPlus: () => _nudgeThrottle(nudge),
            ),
            const SizedBox(height: 12),
            _sliderCard(
              title: 'Steer',
              value: steer,
              onChanged: (v) => steer = v,
              onMinus: () => _nudgeSteer(-nudge),
              onPlus: () => _nudgeSteer(nudge),
            ),
          ],
        );

        final rightColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _quickPadCard(),
            const SizedBox(height: 12),
            _telemetryCard(),
            const SizedBox(height: 12),
            _mowerControlCard(),
          ],
        );

        return Scaffold(
          appBar: _appBar(context),
          backgroundColor: const Color(0xFFF7F9FC),
          drawer: DrawerScreen(),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  child: isWide
                      ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: leftColumn),
                    const SizedBox(width: 12),
                    Expanded(child: rightColumn),
                  ])
                      : Column(children: [
                    leftColumn,
                    const SizedBox(height: 12),
                    rightColumn,
                  ]),
                ),
              ),
            ),
          ),
        );
      });
    });
  }
}