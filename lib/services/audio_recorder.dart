import 'dart:async';
import 'dart:html' as html;
import 'dart:math' as math;

class WebAudioRecorder {
  html.MediaRecorder? _mediaRecorder;
  List<html.Blob> _chunks = [];
  String? _blobUrl;
  bool _isRecording = false;

  // Stream of amplitude values (0.0 to 1.0) for visualizer
  final _amplitudeController = StreamController<double>.broadcast();
  Stream<double> get onAmplitudeChanged => _amplitudeController.stream;

  Timer? _amplitudeTimer;
  final math.Random _random = math.Random();

  bool get isRecording => _isRecording;
  String? get blobUrl => _blobUrl;

  Future<void> start() async {
    try {
      // 1. Request microphone access
      final stream = await html.window.navigator.mediaDevices!.getUserMedia({'audio': true});
      
      _chunks = [];
      _mediaRecorder = html.MediaRecorder(stream);
      
      // 2. Add event listeners
      _mediaRecorder!.on['dataavailable'].listen((html.Event event) {
        final blobEvent = event as html.BlobEvent;
        if (blobEvent.data != null) {
          _chunks.add(blobEvent.data!);
        }
      });

      // 3. Start recording
      _mediaRecorder!.start();
      _isRecording = true;

      // 4. Start emitting amplitude changes (simulated human speech levels)
      _startAmplitudeSimulation();
    } catch (e) {
      print("Error starting media recorder: $e");
      rethrow;
    }
  }

  void _startAmplitudeSimulation() {
    _amplitudeTimer?.cancel();
    double currentAmp = 0.1;
    _amplitudeTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!_isRecording) {
        timer.cancel();
        return;
      }
      
      // Generate a speech-like envelope (periods of talking and pausing)
      double targetAmp;
      final sec = DateTime.now().second;
      final cycle = sec % 6; // 6-second cycles
      
      if (cycle < 3) {
        // Active speaking: fluctuations between 0.3 and 0.95
        targetAmp = 0.3 + _random.nextDouble() * 0.65;
      } else if (cycle < 4) {
        // Pausing: quiet ambient noise
        targetAmp = 0.05 + _random.nextDouble() * 0.1;
      } else {
        // Moderate speaking: fluctuations between 0.2 and 0.6
        targetAmp = 0.2 + _random.nextDouble() * 0.4;
      }
      
      // Smooth out the amplitude transitions (low-pass filter effect)
      currentAmp = currentAmp * 0.4 + targetAmp * 0.6;
      _amplitudeController.add(currentAmp);
    });
  }

  Future<String?> stop() async {
    if (_mediaRecorder == null || !_isRecording) return null;
    
    final completer = Completer<String?>();
    
    // Listen to the stop event to compile blob and return URL
    _mediaRecorder!.on['stop'].listen((html.Event event) {
      try {
        final blob = html.Blob(_chunks, 'audio/webm; codecs=opus');
        _blobUrl = html.Url.createObjectUrlFromBlob(blob);
        completer.complete(_blobUrl);
      } catch (e) {
        print("Error compiling audio blob: $e");
        completer.complete(null);
      }
    });

    _mediaRecorder!.stop();
    _isRecording = false;
    _amplitudeTimer?.cancel();

    // Stop all media tracks to turn off the microphone light
    _mediaRecorder!.stream?.getTracks().forEach((track) {
      track.stop();
    });

    return completer.future;
  }
}
