import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

enum GameSound {
  select,
  number,
  note,
  rebound,
  conflict,
  magic,
  cageComplete,
  victory,
}

typedef WavPlayback = Future<void> Function(Uint8List wav, double volume);

class SoundService {
  SoundService({WavPlayback? playback})
    : _playback = playback ?? _playWithAudioPlayer;

  final WavPlayback _playback;
  final Map<String, Uint8List> _cache = {};

  bool enabled = true;

  Future<void> play(
    GameSound sound, {
    int number = 1,
    double volume = 0.58,
  }) async {
    if (!enabled) return;
    final normalizedNumber = number.clamp(1, 9);
    final key = '${sound.name}:$normalizedNumber';
    final wav = _cache.putIfAbsent(
      key,
      () => synthesize(sound, number: normalizedNumber),
    );
    try {
      await _playback(wav, volume.clamp(0, 1));
    } on Object {
      // Audio is decorative. Browser autoplay policies, missing devices, or
      // unavailable test plugins must never interrupt the puzzle.
    }
  }

  static Uint8List synthesize(GameSound sound, {int number = 1}) {
    final normalizedNumber = number.clamp(1, 9);
    final motif = switch (sound) {
      GameSound.select => const [_Tone(650, 0.07, 0), _Tone(820, 0.08, 0.045)],
      GameSound.number => [
        _Tone(430 + normalizedNumber * 42.0, 0.15, 0),
        _Tone(860 + normalizedNumber * 31.0, 0.09, 0.055, gain: 0.34),
      ],
      GameSound.note => const [
        _Tone(1120, 0.045, 0, gain: 0.32),
        _Tone(1480, 0.04, 0.035, gain: 0.2),
      ],
      GameSound.rebound => const [
        _Tone(560, 0.08, 0),
        _Tone(390, 0.09, 0.055),
        _Tone(620, 0.08, 0.11, gain: 0.4),
      ],
      GameSound.conflict => const [
        _Tone(230, 0.13, 0, gain: 0.48),
        _Tone(185, 0.16, 0.08, gain: 0.44),
      ],
      GameSound.magic => const [
        _Tone(880, 0.1, 0),
        _Tone(1175, 0.11, 0.07),
        _Tone(1568, 0.16, 0.14, gain: 0.5),
      ],
      GameSound.cageComplete => const [
        _Tone(784, 0.12, 0),
        _Tone(1047, 0.14, 0.085),
        _Tone(1319, 0.18, 0.17, gain: 0.5),
      ],
      GameSound.victory => const [
        _Tone(523, 0.18, 0),
        _Tone(659, 0.18, 0.11),
        _Tone(784, 0.18, 0.22),
        _Tone(1047, 0.42, 0.33),
        _Tone(659, 0.38, 0.33, gain: 0.45),
        _Tone(784, 0.38, 0.33, gain: 0.45),
      ],
    };
    return _synthesizeWav(motif);
  }

  static Uint8List _synthesizeWav(List<_Tone> tones, {int sampleRate = 22050}) {
    final totalSeconds = tones.fold<double>(
      0,
      (longest, tone) => math.max(longest, tone.start + tone.duration),
    );
    final sampleCount = math.max(1, (totalSeconds * sampleRate).ceil());
    final pcmBytes = sampleCount * 2;
    final bytes = ByteData(44 + pcmBytes);

    void ascii(int offset, String value) {
      for (var index = 0; index < value.length; index++) {
        bytes.setUint8(offset + index, value.codeUnitAt(index));
      }
    }

    ascii(0, 'RIFF');
    bytes.setUint32(4, 36 + pcmBytes, Endian.little);
    ascii(8, 'WAVE');
    ascii(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    ascii(36, 'data');
    bytes.setUint32(40, pcmBytes, Endian.little);

    for (var sample = 0; sample < sampleCount; sample++) {
      final time = sample / sampleRate;
      var mixed = 0.0;
      for (final tone in tones) {
        final localTime = time - tone.start;
        if (localTime < 0 || localTime >= tone.duration) continue;
        final attack = math.min(1.0, localTime / 0.008);
        final release = math.min(1.0, (tone.duration - localTime) / 0.045);
        final decay = math.exp(-localTime * 5.2);
        final envelope = attack * release * decay * tone.gain;
        final phase = 2 * math.pi * tone.frequency * localTime;
        final xylophone =
            math.sin(phase) +
            0.26 * math.sin(phase * 2.01) +
            0.1 * math.sin(phase * 3.98);
        mixed += xylophone * envelope;
      }
      final driven = mixed * 0.72;
      final softened = driven / (1 + driven.abs()) * 0.62;
      bytes.setInt16(
        44 + sample * 2,
        (softened * 32767).round().clamp(-32768, 32767),
        Endian.little,
      );
    }
    return bytes.buffer.asUint8List();
  }

  static Future<void> _playWithAudioPlayer(Uint8List wav, double volume) async {
    final player = AudioPlayer();
    try {
      await player.play(
        BytesSource(wav),
        volume: volume,
        mode: PlayerMode.lowLatency,
      );
      await player.onPlayerComplete.first.timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
    } finally {
      await player.dispose();
    }
  }
}

class _Tone {
  const _Tone(this.frequency, this.duration, this.start, {this.gain = 0.62});

  final double frequency;
  final double duration;
  final double start;
  final double gain;
}
