import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

class SurvivorAudioService {
  SurvivorAudioService();

  static const soundtrackAsset = 'game/audio/soundtrack_loop.wav';
  static const moveAsset = 'game/audio/move.wav';
  static const shootAsset = 'game/audio/shoot.wav';
  static const pickupAsset = 'game/audio/pickup.wav';
  static const hurtAsset = 'game/audio/hurt.wav';
  static const dashAsset = 'game/audio/dash.wav';
  static const powerupAsset = 'game/audio/powerup.wav';
  static const deathAsset = 'game/audio/death.wav';

  final AudioPlayer _musicPlayer = AudioPlayer(playerId: 'survivor_music');
  bool _musicStarted = false;
  bool _muted = false;

  bool get isMuted => _muted;

  Future<void> startMusic() async {
    if (_muted) return;
    if (_musicStarted) return;

    try {
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer.setVolume(0.28);
      await _musicPlayer.play(AssetSource(soundtrackAsset));
      _musicStarted = true;
    } catch (_) {
      _musicStarted = false;
    }
  }

  Future<void> pauseMusic() async {
    if (!_musicStarted) return;
    try {
      await _musicPlayer.pause();
    } catch (_) {}
  }

  Future<void> resumeMusic() async {
    if (_muted) return;
    if (!_musicStarted) {
      await startMusic();
      return;
    }

    try {
      await _musicPlayer.resume();
    } catch (_) {}
  }

  Future<void> stopMusic() async {
    try {
      await _musicPlayer.stop();
    } catch (_) {}
    _musicStarted = false;
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    if (_muted) {
      await pauseMusic();
    } else {
      await resumeMusic();
    }
  }

  Future<void> playMove() => _playEffect(moveAsset, volume: 0.14);
  Future<void> playShoot() => _playEffect(shootAsset, volume: 0.22);
  Future<void> playPickup() => _playEffect(pickupAsset, volume: 0.26);
  Future<void> playHurt() => _playEffect(hurtAsset, volume: 0.34);
  Future<void> playDash() => _playEffect(dashAsset, volume: 0.26);
  Future<void> playPowerup() => _playEffect(powerupAsset, volume: 0.32);
  Future<void> playDeath() => _playEffect(deathAsset, volume: 0.40);

  Future<void> dispose() async {
    await stopMusic();
    try {
      await _musicPlayer.dispose();
    } catch (_) {}
  }

  Future<void> _playEffect(String asset, {double volume = 1}) async {
    if (_muted) return;

    final player = AudioPlayer();
    StreamSubscription<void>? completionSubscription;
    try {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(volume);
      completionSubscription = player.onPlayerComplete.listen((_) {
        final subscription = completionSubscription;
        completionSubscription = null;
        if (subscription != null) {
          unawaited(subscription.cancel());
        }
        unawaited(player.dispose());
      });
      await player.play(AssetSource(asset));
    } catch (_) {
      if (completionSubscription != null) {
        await completionSubscription!.cancel();
      }
      unawaited(player.dispose());
    }
  }
}
