import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Sound cues used across Aurora's motion language.
///
/// Each cue maps to a small, locally synthesized WAV asset (no network fetch).
/// The set forms a soft, glassy/marimba-like palette so frequent interactions
/// never feel noisy.
enum SoundCue {
  tap('audio/tap.wav', 0.32),
  toggle('audio/toggle.wav', 0.42),
  send('audio/send.wav', 0.55),
  receive('audio/receive.wav', 0.48),
  tick('audio/tick.wav', 0.10),
  complete('audio/complete.wav', 0.46),
  rise('audio/rise.wav', 0.42),
  settle('audio/settle.wav', 0.34),
  error('audio/error.wav', 0.40);

  const SoundCue(this.asset, this.volume);

  /// Path relative to Flutter's `assets/` folder (audioplayers prefix).
  final String asset;

  /// Default mix level (0–1).
  final double volume;
}

/// Lightweight, failure-tolerant UI sound player.
///
/// Design choices:
/// * One preloaded low-latency player per cue, so replay has minimal latency.
/// * iOS audio session uses the ambient category (`respectSilence: true`), so
///   cues mix with music and honour the ring/silent switch.
/// * Every platform call is wrapped: missing plugins (tests, unsupported
///   platforms) simply disable audio without affecting the UI.
class SoundService {
  SoundService._();

  static final SoundService instance = SoundService._();

  final Map<SoundCue, AudioPlayer> _players = <SoundCue, AudioPlayer>{};
  final Set<SoundCue> _preparing = <SoundCue>{};
  bool _initialized = false;
  bool _disposed = false;
  DateTime _lastTick = DateTime.fromMillisecondsSinceEpoch(0);

  /// Master switch, wired to the app's sound preference.
  bool enabled = true;

  /// Preloads all cues. Safe to call more than once; never throws.
  Future<void> preload() async {
    if (_initialized || _disposed) return;
    _initialized = true;
    for (final SoundCue cue in SoundCue.values) {
      // Each cue is independently guarded inside [_prepare].
      // ignore: discarded_futures
      _prepare(cue);
    }
  }

  Future<AudioPlayer?> _prepare(SoundCue cue) async {
    if (_disposed) return null;
    final AudioPlayer? existing = _players[cue];
    if (existing != null) return existing;
    if (_preparing.contains(cue)) return null;
    _preparing.add(cue);
    AudioPlayer? player;
    try {
      player = AudioPlayer(playerId: 'aurora_${cue.name}');
      await player.setAudioContext(
        AudioContextConfig(respectSilence: true).build(),
      );
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(cue.volume);
      await player.setSource(AssetSource(cue.asset));
      _players[cue] = player;
      return player;
    } catch (error) {
      // Expected on platforms without the plugin (unit tests, some desktops).
      debugPrint('Aurora sound cue "${cue.name}" unavailable: $error');
      try {
        await player?.dispose();
      } catch (_) {}
      return null;
    } finally {
      _preparing.remove(cue);
    }
  }

  /// Plays a cue. Rate-limits the streaming tick so typewriter output sounds
  /// like a gentle texture instead of a machine gun.
  Future<void> play(SoundCue cue) async {
    if (!enabled || _disposed) return;
    final DateTime now = DateTime.now();
    if (cue == SoundCue.tick) {
      if (now.difference(_lastTick).inMilliseconds < 68) return;
      _lastTick = now;
    }
    try {
      AudioPlayer? player = _players[cue];
      player ??= await _prepare(cue);
      if (player == null) return;
      await player.stop();
      await player.resume();
    } catch (_) {
      // UI sound must never break an interaction.
    }
  }

  /// Convenience for call sites that do not await.
  void fire(SoundCue cue) {
    // ignore: discarded_futures
    play(cue);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final AudioPlayer player in _players.values) {
      try {
        await player.dispose();
      } catch (_) {}
    }
    _players.clear();
  }
}
