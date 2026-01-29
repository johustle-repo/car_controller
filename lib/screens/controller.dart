// lib/controller.dart
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

/// Simple data models
class RoverEcho {
  final int throttle;
  final int steer;
  final bool ack;
  final int ts;
  RoverEcho({required this.throttle, required this.steer, required this.ack, required this.ts});

  factory RoverEcho.from(dynamic v) {
    if (v is Map) {
      int _toInt(dynamic x) => int.tryParse('$x') ?? 0;
      return RoverEcho(
        throttle: _toInt(v['throttle']),
        steer: _toInt(v['steer']),
        ack: (v['ack'] ?? true) == true,
        ts: _toInt(v['ts']),
      );
    }
    return RoverEcho(throttle: 0, steer: 0, ack: false, ts: 0);
  }
}

class RoverPresence {
  final DateTime? lastSeen;
  final bool online;
  RoverPresence({required this.lastSeen, required this.online});
}

class MowerState {
  final bool on;
  final int? ts;
  MowerState({required this.on, this.ts});
}

/// Central controller for Manual RTDB interactions.
class RoverController {
  // ---- RTDB paths ----
  static const String kCmdPath        = 'rover/commands';
  static const String kEStopPath      = 'rover/flags/estop';
  static const String kEchoPath       = 'rover/echo';
  static const String kPresencePath   = 'rover/presence';
  static const String kRainPath       = 'rover/sensors/rain';
  static const String kMowerPath      = 'rover/actuators/mower';

  RoverController._internal();
  static final RoverController instance = RoverController._internal();

  final FirebaseDatabase _db = FirebaseDatabase.instance;

  late final DatabaseReference _cmdRef      = _db.ref(kCmdPath);
  late final DatabaseReference _estopRef    = _db.ref(kEStopPath);
  late final DatabaseReference _echoRef     = _db.ref(kEchoPath);
  late final DatabaseReference _presenceRef = _db.ref(kPresencePath);
  late final DatabaseReference _rainRef     = _db.ref(kRainPath);
  late final DatabaseReference _mowerRef    = _db.ref(kMowerPath);

  // Broadcast streams
  Stream<DatabaseEvent> get echo$     => _echoRef.onValue.asBroadcastStream();
  Stream<DatabaseEvent> get presence$ => _presenceRef.onValue.asBroadcastStream();
  Stream<DatabaseEvent> get rain$     => _rainRef.onValue.asBroadcastStream();
  Stream<DatabaseEvent> get mower$    => _mowerRef.onValue.asBroadcastStream();

  // ---- Payload builder ----
  Map<String, Object> _payload({
    required int throttle,
    required int steer,
    String mode = 'manual', // Defaults to manual, only changes for E-Stop
    int? ts,
  }) {
    final now = ts ?? DateTime.now().millisecondsSinceEpoch;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anon';
    return {'throttle': throttle, 'steer': steer, 'mode': mode, 'ts': now, 'by': uid};
  }

  /// Fire-and-forget manual command.
  /// Clamps values to -100/100.
  Future<void> send({required num throttle, required num steer}) async {
    final t = throttle.clamp(-100, 100).round();
    final s = steer.clamp(-100, 100).round();
    // We strictly send 'manual' mode here.
    await _cmdRef.set(_payload(throttle: t, steer: s, mode: 'manual'));
  }

  /// Emergency stop: turn off mower, zero motion, and set estop flag.
  Future<void> estop() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anon';
    final now = DateTime.now().millisecondsSinceEpoch;

    // 1. Kill actuators
    await _mowerRef.set({'on': false, 'ts': now, 'by': uid});

    // 2. Set E-Stop Flag
    await _estopRef.set({'active': true, 'ts': now, 'by': uid});

    // 3. Send zero velocity command with 'estop' mode identifier
    await _cmdRef.set(_payload(throttle: 0, steer: 0, mode: 'estop'));
  }

  /// Reset E-Stop flag (allow manual control again).
  Future<void> clearEstop() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anon';
    await _estopRef.set({'active': false, 'ts': DateTime.now().millisecondsSinceEpoch, 'by': uid});
  }

  /// Toggle mower motor.
  Future<void> setMower(bool on) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'anon';
    await _mowerRef.set({'on': on, 'ts': DateTime.now().millisecondsSinceEpoch, 'by': uid});
  }

  // ---- Convenience decoders ----

  Stream<RoverEcho> decodedEcho() => echo$.map((e) => RoverEcho.from(e.snapshot.value));

  Stream<MowerState> decodedMower() => mower$.map((e) {
    final v = e.snapshot.value;
    if (v is Map) {
      return MowerState(on: (v['on'] ?? false) == true, ts: int.tryParse('${v['ts'] ?? ''}'));
    }
    return MowerState(on: v == true, ts: null);
  });

  Stream<bool> rainWet() => rain$.map((e) {
    final v = e.snapshot.value;
    if (v is bool) return v;
    if (v is Map && v['wet'] is bool) return v['wet'] as bool;
    return false;
  });

  /// Calculates online status based on the last heartbeat timestamp.
  Stream<RoverPresence> decodedPresence({Duration onlineGrace = const Duration(seconds: 10)}) =>
      presence$.map((e) {
        int? last = (e.snapshot.value is Map) ? int.tryParse('${(e.snapshot.value as Map)['lastSeen'] ?? ''}') : null;
        final lastDt = (last != null && last > 0) ? DateTime.fromMillisecondsSinceEpoch(last).toLocal() : null;
        final online = lastDt != null && DateTime.now().difference(lastDt) < onlineGrace;
        return RoverPresence(lastSeen: lastDt, online: online);
      });
}