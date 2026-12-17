import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_grid_quest/services/sound_service.dart';

void main() {
  test('all cartoon effects synthesize valid non-empty PCM WAV data', () {
    for (final sound in GameSound.values) {
      final wav = SoundService.synthesize(sound, number: 7);
      expect(wav.length, greaterThan(44), reason: sound.name);
      expect(ascii.decode(wav.sublist(0, 4)), 'RIFF');
      expect(ascii.decode(wav.sublist(8, 12)), 'WAVE');
      expect(ascii.decode(wav.sublist(36, 40)), 'data');
      expect(
        ByteData.sublistView(wav).getUint32(40, Endian.little),
        wav.length - 44,
      );
    }
  });

  test('mute gate prevents playback and enabled mode plays bytes', () async {
    var playCount = 0;
    Uint8List? received;
    final service = SoundService(
      playback: (wav, volume) async {
        playCount++;
        received = wav;
      },
    );

    service.enabled = false;
    await service.play(GameSound.number, number: 4);
    expect(playCount, 0);

    service.enabled = true;
    await service.play(GameSound.number, number: 4);
    expect(playCount, 1);
    expect(received, isNotNull);
    expect(received, isNotEmpty);
  });

  test('playback failures silently degrade without escaping', () async {
    final service = SoundService(
      playback: (_, _) => Future<void>.error(StateError('no audio device')),
    );

    await expectLater(service.play(GameSound.victory), completes);
  });
}
