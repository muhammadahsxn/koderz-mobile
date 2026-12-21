/// The sounds of the game. They are calculated here, so there are no files.
library;

import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../services/local_store.dart';

class GameSound {
  GameSound(this._store);

  static const _key = 'koderz-sound';

  final LocalStore _store;
  final _players = <String, AudioPlayer>{};

  late bool isOn = _store.read(_key) != '0';

  void toggle() {
    isOn = !isOn;
    _store.write(_key, isOn ? '1' : '0');
  }

  Future<void> beep(
    double frequency, [
    double length = 0.09,
    double delay = 0,
  ]) async {
    if (!isOn) return;
    try {
      await Future<void>.delayed(
        Duration(milliseconds: (delay * 1000).round()),
      );
      // One player for each sound, so that the notes can overlap.
      final player = _players['$frequency $length'] ??= AudioPlayer();
      await player.play(
        BytesSource(makeTone(frequency, length), mimeType: 'audio/wav'),
      );
    } catch (error) {
      debugPrint('No sound: $error'); // the game works without it
    }
  }

  void dispose() {
    for (final player in _players.values) {
      player.dispose().ignore();
    }
  }
}

/// A soft triangle tone that fades out, as a WAV file.
@visibleForTesting
Uint8List makeTone(double frequency, double length) {
  const rate = 22050;
  final count = (rate * length).round();
  final data = ByteData(44 + count * 2);
  void text(int at, String value) {
    for (final (index, unit) in value.codeUnits.indexed) {
      data.setUint8(at + index, unit);
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, 36 + count * 2, Endian.little);
  text(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // not compressed
    ..setUint16(22, 1, Endian.little) // one channel
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, count * 2, Endian.little);

  for (var i = 0; i < count; i++) {
    final phase = (i / rate * frequency) % 1;
    final triangle = 4 * (phase - 0.5).abs() - 1;
    final volume = 0.09 * pow(0.001 / 0.09, i / count);
    data.setInt16(
      44 + i * 2,
      (triangle * volume * 32767).round(),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}
