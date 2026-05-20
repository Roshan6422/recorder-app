import 'dart:async';
import 'dart:js_util' as js_util;
import 'dart:math' as math;
import 'package:flutter/material.dart';

enum CallState { idle, calling, connected, recording, ended }

class CallRecord {
  final String id;
  final String number;
  final String contactName;
  final DateTime timestamp;
  final Duration duration;
  final String audioUrl;
  final String direction; // 'incoming' or 'outgoing'
  String notes;
  String category; // 'Sales', 'Support', 'Personal', 'General'

  CallRecord({
    required this.id,
    required this.number,
    required this.contactName,
    required this.timestamp,
    required this.duration,
    required this.audioUrl,
    required this.direction,
    required this.notes,
    required this.category,
  });

  CallRecord copyWith({
    String? notes,
    String? category,
  }) {
    return CallRecord(
      id: id,
      number: number,
      contactName: contactName,
      timestamp: timestamp,
      duration: duration,
      audioUrl: audioUrl,
      direction: direction,
      notes: notes ?? this.notes,
      category: category ?? this.category,
    );
  }
}

class Contact {
  final String name;
  final String number;
  final String initials;
  final Color avatarColor;

  Contact({
    required this.name,
    required this.number,
    required this.initials,
    required this.avatarColor,
  });
}

class CallManager extends ChangeNotifier {
  // Service Instances
  late final dynamic _recorder;
  late final dynamic _player;

  // Active Dialer/Call State
  CallState _callState = CallState.idle;
  String _dialerInput = '';
  String _activeNumber = '';
  String _activeContactName = 'Unknown Caller';
  int _callSeconds = 0;
  String _activeNotes = '';
  String _activeCategory = 'General';
  double _currentAmplitude = 0.0;
  bool _isMuted = false;
  Timer? _callTimer;
  StreamSubscription<double>? _amplitudeSub;

  // Player State
  String? _playingRecordId;
  Duration _playerPosition = Duration.zero;
  Duration _playerDuration = Duration.zero;
  bool _isPlayerPlaying = false;
  double _playbackSpeed = 1.0;
  double _playbackVolume = 0.8;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<bool>? _stateSub;

  // Filters & Search
  String _searchQuery = '';
  String _selectedFilterCategory = 'All';
  String _selectedFilterDirection = 'All';
  String _selectedFilterDate = 'All'; // 'All', 'Today', 'Last 7 Days'

  // Mock Contacts List
  final List<Contact> _contacts = [
    Contact(name: 'Amara Perera', number: '+94 77 111 2222', initials: 'AP', avatarColor: Colors.teal),
    Contact(name: 'Nimal Silva', number: '+94 71 333 4444', initials: 'NS', avatarColor: Colors.blueAccent),
    Contact(name: 'Kamal Gunawardena', number: '+94 72 555 6666', initials: 'KG', avatarColor: Colors.indigo),
    Contact(name: 'Sarah Jenkins', number: '+1 555 019 2834', initials: 'SJ', avatarColor: Colors.deepOrange),
    Contact(name: 'Tech Support Hotline', number: '1919', initials: 'TS', avatarColor: Colors.purple),
    Contact(name: 'Samantha Wickramasinghe', number: '+94 77 888 9999', initials: 'SW', avatarColor: Colors.pink),
  ];

  // Call Logs Repository
  final List<CallRecord> _records = [];

  // Getters
  CallState get callState => _callState;
  String get dialerInput => _dialerInput;
  String get activeNumber => _activeNumber;
  String get activeContactName => _activeContactName;
  int get callSeconds => _callSeconds;
  String get activeNotes => _activeNotes;
  String get activeCategory => _activeCategory;
  double get currentAmplitude => _currentAmplitude;
  bool get isMuted => _isMuted;
  List<Contact> get contacts => _contacts;
  
  String? get playingRecordId => _playingRecordId;
  Duration get playerPosition => _playerPosition;
  Duration get playerDuration => _playerDuration;
  bool get isPlayerPlaying => _isPlayerPlaying;
  double get playbackSpeed => _playbackSpeed;
  double get playbackVolume => _playbackVolume;

  String get searchQuery => _searchQuery;
  String get selectedFilterCategory => _selectedFilterCategory;
  String get selectedFilterDirection => _selectedFilterDirection;
  String get selectedFilterDate => _selectedFilterDate;

  // Initialize
  CallManager(dynamic recorder, dynamic player) {
    _recorder = recorder;
    _player = player;

    // Set up player listeners
    _posSub = _player.onPositionChanged.listen((pos) {
      _playerPosition = pos;
      notifyListeners();
    });

    _durSub = _player.onDurationChanged.listen((dur) {
      _playerDuration = dur;
      notifyListeners();
    });

    _stateSub = _player.onStateChanged.listen((playing) {
      _isPlayerPlaying = playing;
      if (!playing && _playingRecordId != null && _playerPosition == Duration.zero) {
        _playingRecordId = null;
      }
      notifyListeners();
    });

    // Populate mock call history so app looks rich initially
    _populateMockHistory();
  }

  void _populateMockHistory() {
    final now = DateTime.now();
    _records.addAll([
      CallRecord(
        id: 'mock_1',
        number: '+94 77 111 2222',
        contactName: 'Amara Perera',
        timestamp: now.subtract(const Duration(hours: 2, minutes: 15)),
        duration: const Duration(minutes: 3, seconds: 45),
        audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
        direction: 'incoming',
        notes: 'Discussed client proposal terms. Requested 10% discount on first invoice.',
        category: 'Sales',
      ),
      CallRecord(
        id: 'mock_2',
        number: '+94 71 333 4444',
        contactName: 'Nimal Silva',
        timestamp: now.subtract(const Duration(days: 1, hours: 4)),
        duration: const Duration(minutes: 1, seconds: 20),
        audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
        direction: 'outgoing',
        notes: 'Followed up on technical onboarding issue. Resolved connection settings.',
        category: 'Support',
      ),
      CallRecord(
        id: 'mock_3',
        number: '+1 555 019 2834',
        contactName: 'Sarah Jenkins',
        timestamp: now.subtract(const Duration(days: 3, hours: 1)),
        duration: const Duration(minutes: 5, seconds: 12),
        audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
        direction: 'outgoing',
        notes: 'Quarterly review presentation prep. Discussed team budget allocations.',
        category: 'General',
      ),
      CallRecord(
        id: 'mock_4',
        number: '1919',
        contactName: 'Tech Support Hotline',
        timestamp: now.subtract(const Duration(days: 5)),
        duration: const Duration(minutes: 10, seconds: 5),
        audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
        direction: 'incoming',
        notes: 'Network outage troubleshooting call. Resolved DNS routing problems.',
        category: 'Support',
      ),
      CallRecord(
        id: 'mock_5',
        number: '+94 72 555 6666',
        contactName: 'Kamal Gunawardena',
        timestamp: now.subtract(const Duration(days: 6, hours: 8)),
        duration: const Duration(minutes: 2, seconds: 10),
        audioUrl: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-5.mp3',
        direction: 'incoming',
        notes: 'Spoke briefly about weekend schedules and social gatherings.',
        category: 'Personal',
      ),
    ]);
  }

  // Filtered list of records
  List<CallRecord> get filteredRecords {
    return _records.where((rec) {
      // 1. Search Query check
      final query = _searchQuery.toLowerCase();
      final matchesQuery = query.isEmpty ||
          rec.number.contains(query) ||
          rec.contactName.toLowerCase().contains(query) ||
          rec.notes.toLowerCase().contains(query);

      if (!matchesQuery) return false;

      // 2. Category Filter
      if (_selectedFilterCategory != 'All' && rec.category != _selectedFilterCategory) {
        return false;
      }

      // 3. Direction Filter
      if (_selectedFilterDirection != 'All' && rec.direction != _selectedFilterDirection.toLowerCase()) {
        return false;
      }

      // 4. Date Filter
      if (_selectedFilterDate != 'All') {
        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        if (_selectedFilterDate == 'Today') {
          if (rec.timestamp.isBefore(todayStart)) return false;
        } else if (_selectedFilterDate == 'Last 7 Days') {
          final sevenDaysAgo = todayStart.subtract(const Duration(days: 7));
          if (rec.timestamp.isBefore(sevenDaysAgo)) return false;
        }
      }

      return true;
    }).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp)); // Latest first
  }

  // Dialer actions
  void appendDialerInput(String value) {
    if (_dialerInput.length < 15) {
      _dialerInput += value;
      // Play DTMF tone
      _playKeypadTone(value);
      notifyListeners();
    }
  }

  void backspaceDialerInput() {
    if (_dialerInput.isNotEmpty) {
      _dialerInput = _dialerInput.substring(0, _dialerInput.length - 1);
      _playKeypadTone('back');
      notifyListeners();
    }
  }

  void clearDialerInput() {
    _dialerInput = '';
    notifyListeners();
  }

  void setDialerInput(String value) {
    _dialerInput = value;
    notifyListeners();
  }

  // Active call notes & category updates
  void updateActiveNotes(String val) {
    _activeNotes = val;
    notifyListeners();
  }

  void updateActiveCategory(String val) {
    _activeCategory = val;
    notifyListeners();
  }

  void toggleMute() {
    _isMuted = !_isMuted;
    notifyListeners();
  }

  // Active recording workflow
  Future<void> startCall({String? numberOverride, String direction = 'outgoing'}) async {
    final number = numberOverride ?? _dialerInput;
    if (number.trim().isEmpty) return;

    _activeNumber = number;
    _activeContactName = _resolveContactName(number);
    _callState = CallState.calling;
    _callSeconds = 0;
    _activeNotes = '';
    _activeCategory = 'General';
    _isMuted = false;
    notifyListeners();

    // Play virtual ring tone, then connect
    _playTone(400.0, 150.0);
    
    // Simulate call connecting after 1.5 seconds
    Timer(const Duration(milliseconds: 1500), () async {
      if (_callState != CallState.calling) return; // Placed call was canceled
      
      _callState = CallState.connected;
      notifyListeners();

      try {
        // Start microphone recording
        await _recorder.start();
        _callState = CallState.recording;
        
        // Listen to amplitude stream
        _amplitudeSub = _recorder.onAmplitudeChanged.listen((amp) {
          _currentAmplitude = _isMuted ? 0.0 : amp;
          notifyListeners();
        });

        // Start call duration timer
        _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          _callSeconds++;
          notifyListeners();
        });
      } catch (e) {
        print("Microphone access denied or audio issue: $e");
        // Fallback: Proceed with simulated recording even if mic is blocked/denied
        _callState = CallState.recording;
        _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          _callSeconds++;
          notifyListeners();
        });
        
        _amplitudeSub = Stream.periodic(const Duration(milliseconds: 100), (_) {
          if (_isMuted) return 0.0;
          return 0.1 + math.Random().nextDouble() * 0.7;
        }).listen((amp) {
          _currentAmplitude = amp;
          notifyListeners();
        });
      }
      notifyListeners();
    });
  }

  Future<void> endCall({bool discard = false}) async {
    if (_callState == CallState.idle) return;

    _callTimer?.cancel();
    _callTimer = null;
    _amplitudeSub?.cancel();
    _amplitudeSub = null;
    _currentAmplitude = 0.0;

    String? audioBlobUrl;
    try {
      audioBlobUrl = await _recorder.stop();
    } catch (e) {
      print("Recorder stop failed: $e");
    }

    if (!discard && _callSeconds > 0) {
      // Add record to history
      final recordId = 'rec_${DateTime.now().millisecondsSinceEpoch}';
      final newRecord = CallRecord(
        id: recordId,
        number: _activeNumber,
        contactName: _activeContactName,
        timestamp: DateTime.now(),
        duration: Duration(seconds: _callSeconds),
        // Use recorded blob, or fallback to mock song if empty/null
        audioUrl: audioBlobUrl ?? 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
        direction: 'outgoing',
        notes: _activeNotes.trim().isEmpty ? 'No notes captured.' : _activeNotes,
        category: _activeCategory,
      );
      _records.insert(0, newRecord); // Add at top
    }

    _callState = CallState.idle;
    _dialerInput = '';
    notifyListeners();
  }

  // Audio Playback Controls
  void playRecord(CallRecord record) {
    if (_playingRecordId == record.id) {
      if (_isPlayerPlaying) {
        _player.pause();
      } else {
        _player.resume();
      }
    } else {
      _playingRecordId = record.id;
      _player.play(record.audioUrl);
      _player.setPlaybackRate(_playbackSpeed);
      _player.setVolume(_playbackVolume);
    }
    notifyListeners();
  }

  void seekPlayer(double seconds) {
    _player.seek(Duration(milliseconds: (seconds * 1000).toInt()));
  }

  void setPlaybackSpeed(double speed) {
    _playbackSpeed = speed;
    _player.setPlaybackRate(speed);
    notifyListeners();
  }

  void setPlaybackVolume(double volume) {
    _playbackVolume = volume;
    _player.setVolume(volume);
    notifyListeners();
  }

  void stopPlayer() {
    _player.stop();
    _playingRecordId = null;
    notifyListeners();
  }

  // Log Actions
  void deleteRecord(String recordId) {
    if (_playingRecordId == recordId) {
      stopPlayer();
    }
    _records.removeWhere((rec) => rec.id == recordId);
    notifyListeners();
  }

  void updateRecordNotes(String recordId, String notes) {
    final index = _records.indexWhere((rec) => rec.id == recordId);
    if (index != -1) {
      _records[index].notes = notes;
      notifyListeners();
    }
  }

  void updateRecordCategory(String recordId, String category) {
    final index = _records.indexWhere((rec) => rec.id == recordId);
    if (index != -1) {
      _records[index].category = category;
      notifyListeners();
    }
  }

  // Search & Filters Settings
  void updateSearch(String val) {
    _searchQuery = val;
    notifyListeners();
  }

  void setFilterCategory(String val) {
    _selectedFilterCategory = val;
    notifyListeners();
  }

  void setFilterDirection(String val) {
    _selectedFilterDirection = val;
    notifyListeners();
  }

  void setFilterDate(String val) {
    _selectedFilterDate = val;
    notifyListeners();
  }

  // Analytics Helpers
  int get totalCalls => _records.length;
  
  String get totalDurationFormatted {
    final totalSecs = _records.fold<int>(0, (sum, rec) => sum + rec.duration.inSeconds);
    final hours = totalSecs ~/ 3600;
    final mins = (totalSecs % 3600) ~/ 60;
    final secs = totalSecs % 60;
    
    if (hours > 0) {
      return '${hours}h ${mins}m';
    }
    return '${mins}m ${secs}s';
  }

  int get outgoingCallsCount => _records.where((r) => r.direction == 'outgoing').length;
  int get incomingCallsCount => _records.where((r) => r.direction == 'incoming').length;
  
  Map<String, int> get categoryCounts {
    final counts = {'Sales': 0, 'Support': 0, 'Personal': 0, 'General': 0};
    for (var r in _records) {
      if (counts.containsKey(r.category)) {
        counts[r.category] = counts[r.category]! + 1;
      }
    }
    return counts;
  }

  // Helper resolvers
  String _resolveContactName(String number) {
    for (var contact in _contacts) {
      if (contact.number.replaceAll(' ', '') == number.replaceAll(' ', '') || contact.number == number) {
        return contact.name;
      }
    }
    return 'Unknown Caller';
  }

  // Web DTMF Tone & sound effects helper using browser AudioContext
  void _playKeypadTone(String key) {
    double freq;
    // Map digits to DTMF dual tones frequencies (simplified to a single dominant pleasant tone)
    switch (key) {
      case '1': freq = 697.0; break;
      case '2': freq = 770.0; break;
      case '3': freq = 852.0; break;
      case '4': freq = 941.0; break;
      case '5': freq = 1209.0; break;
      case '6': freq = 1336.0; break;
      case '7': freq = 1477.0; break;
      case '8': freq = 1633.0; break;
      case '9': freq = 1000.0; break;
      case '0': freq = 1100.0; break;
      case '*': freq = 1250.0; break;
      case '#': freq = 1350.0; break;
      case 'back': freq = 350.0; break;
      default: freq = 440.0;
    }
    _playTone(freq, 80.0);
  }

  void _playTone(double frequency, double durationMs) {
    try {
      // Use JS interop to create an AudioContext (dart:web_audio is unavailable)
      final acConstructor = js_util.getProperty(js_util.globalThis, 'AudioContext');
      final context = js_util.callConstructor(acConstructor, []);
      final osc = js_util.callMethod(context, 'createOscillator', []);
      final gain = js_util.callMethod(context, 'createGain', []);
      final destination = js_util.getProperty(context, 'destination');

      js_util.callMethod(osc, 'connect', [gain]);
      js_util.callMethod(gain, 'connect', [destination]);

      js_util.setProperty(osc, 'type', 'sine');
      final oscFreq = js_util.getProperty(osc, 'frequency');
      js_util.setProperty(oscFreq, 'value', frequency);

      final gainParam = js_util.getProperty(gain, 'gain');
      final currentTime = js_util.getProperty<num>(context, 'currentTime').toDouble();
      js_util.callMethod(gainParam, 'setValueAtTime', [0.03, currentTime]);
      js_util.callMethod(gainParam, 'exponentialRampToValueAtTime', [0.001, currentTime + durationMs / 1000.0]);

      js_util.callMethod(osc, 'start', []);
      js_util.callMethod(osc, 'stop', [currentTime + durationMs / 1000.0]);

      // Close context when done
      Timer(Duration(milliseconds: durationMs.toInt() + 50), () {
        js_util.callMethod(context, 'close', []);
      });
    } catch (e) {
      // AudioContext may be blocked by autoplay policies initially, ignore
    }
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    _amplitudeSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    super.dispose();
  }
}
