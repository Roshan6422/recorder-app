import 'dart:async';
import 'dart:html' as html;

class WebAudioPlayer {
  html.AudioElement? _audioElement;
  bool _isPlaying = false;
  String? _currentUrl;
  
  // Streams for state changes
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration>.broadcast();
  final _stateController = StreamController<bool>.broadcast(); // isPlaying

  Stream<Duration> get onPositionChanged => _positionController.stream;
  Stream<Duration> get onDurationChanged => _durationController.stream;
  Stream<bool> get onStateChanged => _stateController.stream;

  bool get isPlaying => _isPlaying;
  String? get currentUrl => _currentUrl;
  
  double get durationSeconds => _audioElement?.duration?.toDouble() ?? 0.0;
  double get positionSeconds => _audioElement?.currentTime?.toDouble() ?? 0.0;
  
  void play(String url) {
    if (_currentUrl == url && _audioElement != null) {
      resume();
      return;
    }

    stop();
    _currentUrl = url;
    _audioElement = html.AudioElement(url);
    _audioElement!.preload = "auto";
    
    // Wire up events
    _audioElement!.onPlay.listen((_) {
      _isPlaying = true;
      _stateController.add(true);
    });

    _audioElement!.onPause.listen((_) {
      _isPlaying = false;
      _stateController.add(false);
    });

    _audioElement!.onLoadedMetadata.listen((_) {
      final secs = _audioElement?.duration?.toDouble() ?? 0.0;
      if (!secs.isNaN) {
        _durationController.add(Duration(milliseconds: (secs * 1000).toInt()));
      }
    });

    _audioElement!.onTimeUpdate.listen((_) {
      final posSecs = _audioElement?.currentTime?.toDouble() ?? 0.0;
      final durSecs = _audioElement?.duration?.toDouble() ?? 0.0;
      
      _positionController.add(Duration(milliseconds: (posSecs * 1000).toInt()));
      if (!durSecs.isNaN) {
        _durationController.add(Duration(milliseconds: (durSecs * 1000).toInt()));
      }
    });

    _audioElement!.onEnded.listen((_) {
      _isPlaying = false;
      _stateController.add(false);
      _positionController.add(Duration.zero);
    });

    _audioElement!.play();
    _isPlaying = true;
    _stateController.add(true);
  }

  void pause() {
    _audioElement?.pause();
    _isPlaying = false;
    _stateController.add(false);
  }

  void resume() {
    _audioElement?.play();
    _isPlaying = true;
    _stateController.add(true);
  }

  void seek(Duration position) {
    if (_audioElement != null) {
      _audioElement!.currentTime = position.inMilliseconds / 1000.0;
    }
  }

  void setPlaybackRate(double rate) {
    if (_audioElement != null) {
      _audioElement!.playbackRate = rate;
    }
  }

  void setVolume(double volume) {
    if (_audioElement != null) {
      // Clamped to 0.0 - 1.0
      _audioElement!.volume = volume.clamp(0.0, 1.0);
    }
  }

  void stop() {
    if (_audioElement != null) {
      _audioElement!.pause();
      _audioElement!.src = '';
      _audioElement = null;
    }
    _isPlaying = false;
    _currentUrl = null;
    _stateController.add(false);
    _positionController.add(Duration.zero);
    _durationController.add(Duration.zero);
  }

  void dispose() {
    stop();
    _positionController.close();
    _durationController.close();
    _stateController.close();
  }
}
