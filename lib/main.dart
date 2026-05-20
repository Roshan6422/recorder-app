import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'dart:ui';

void main() {
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VoiceLog Pro',
      theme: ThemeData.dark().copyWith(
        primaryColor: const Color(0xFF6C63FF),
        scaffoldBackgroundColor: const Color(0xFF0F0F1A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6C63FF),
          secondary: Color(0xFFFF6584),
        ),
      ),
      home: const MainHomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const RecorderTab(),
    const RecordingsTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // For glass bottom nav
      body: Stack(
        children: [
          // Global Premium Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF131124),
                  Color(0xFF0B0A15),
                  Color(0xFF1D1238),
                ],
              ),
            ),
          ),
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
        ],
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6C63FF).withOpacity(0.15),
              blurRadius: 20,
              spreadRadius: 5,
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              selectedItemColor: const Color(0xFFFF6584),
              unselectedItemColor: Colors.white54,
              backgroundColor: Colors.white.withOpacity(0.05),
              elevation: 0,
              showSelectedLabels: true,
              showUnselectedLabels: false,
              onTap: (index) => setState(() => _currentIndex = index),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.mic_none_rounded),
                  activeIcon: Icon(Icons.mic_rounded),
                  label: 'Record',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.headphones_outlined),
                  activeIcon: Icon(Icons.headphones_rounded),
                  label: 'Library',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- GLASS CARD WIDGET ----------------
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
              )
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// ---------------- RECORD TAB ----------------
class RecorderTab extends StatefulWidget {
  const RecorderTab({super.key});

  @override
  State<RecorderTab> createState() => _RecorderTabState();
}

class _RecorderTabState extends State<RecorderTab> with SingleTickerProviderStateMixin {
  static const platform = MethodChannel('com.voicelog/record');

  bool _isRecording = false;
  bool _autoRecord = true;
  bool _isNotificationVisible = true;
  String _statusMessage = 'Awaiting Calls...';
  
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _checkAndLoadSettings();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _checkAndLoadSettings() async {
    await _checkPermissions();
    try {
      await platform.invokeMethod('startBackgroundService'); // Start background listener now that we have mic permission
      final bool autoRecord = await platform.invokeMethod('isAutoRecordEnabled');
      final bool isRecording = await platform.invokeMethod('isRecording');
      final bool isVisible = await platform.invokeMethod('isNotificationVisible');
      setState(() {
        _autoRecord = autoRecord;
        _isNotificationVisible = isVisible;
        _isRecording = isRecording;
        if (_isRecording) {
          _statusMessage = 'Recording Active';
          _pulseController.repeat(reverse: true);
        }
      });
    } catch (_) {}
  }

  Future<void> _checkPermissions() async {
    await [
      Permission.microphone,
      Permission.phone,
      Permission.notification,
    ].request();
  }

  Future<void> _toggleAutoRecord(bool val) async {
    try {
      await platform.invokeMethod('setAutoRecord', {'enabled': val});
      setState(() => _autoRecord = val);
    } catch (_) {}
  }

  Future<void> _toggleNotification(bool val) async {
    try {
      await platform.invokeMethod('setNotificationVisible', {'visible': val});
      setState(() => _isNotificationVisible = val);
    } catch (_) {}
  }

  Future<void> _startRecording() async {
    await _checkPermissions();
    try {
      final bool result = await platform.invokeMethod('startRecording');
      if (result) {
        setState(() {
          _isRecording = true;
          _statusMessage = 'Recording Active';
        });
        _pulseController.repeat(reverse: true);
      }
    } catch (e) {
      setState(() => _statusMessage = 'Error starting');
    }
  }

  Future<void> _stopRecording() async {
    try {
      await platform.invokeMethod('stopRecording');
      setState(() {
        _isRecording = false;
        _statusMessage = 'Saved Successfully';
      });
      _pulseController.stop();
      _pulseController.reset();
    } catch (_) {}
  }

  void _openAccessibilitySettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1D1238),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('VoiceLog Access', style: TextStyle(color: Colors.white)),
        content: const Text(
          "To record call audio clearly, you MUST enable the VoiceLog accessibility service in your phone's settings.\n\n"
          "Go to: Settings -> Accessibility -> Downloaded Apps -> VoiceLog -> Toggle ON.",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it', style: TextStyle(color: Color(0xFFFF6584))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'VoiceLog',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    color: Colors.white,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.settings_accessibility_rounded, color: Color(0xFF6C63FF), size: 28),
                  onPressed: _openAccessibilitySettings,
                )
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                    onTap: _isRecording ? _stopRecording : _startRecording,
                    child: AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _isRecording ? _pulseAnimation.value : 1.0,
                          child: Container(
                            width: 180,
                            height: 180,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: _isRecording 
                                  ? [const Color(0xFFFF4B4B), const Color(0xFFC62828)]
                                  : [const Color(0xFFFF6584), const Color(0xFFFF4B4B)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (const Color(0xFFFF4B4B)).withOpacity(0.5),
                                  blurRadius: _isRecording ? 50 : 30,
                                  spreadRadius: _isRecording ? 10 : 5,
                                )
                              ],
                            ),
                            child: Icon(
                              _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                              color: Colors.white,
                              size: 70,
                            ),
                          ),
                        );
                      }
                    ),
                  ),
                  const SizedBox(height: 40),
                  Text(
                    _isRecording ? 'RECORDING IN PROGRESS' : 'READY TO RECORD',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.0,
                      color: Color(0xFFFF6584),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _statusMessage,
                    style: const TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                ],
              ),
            ),
          
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 0.0),
            child: GlassCard(
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFFFF6584),
                    title: const Text('Auto-Record Calls', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    subtitle: const Text('Start automatically on call answer', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    value: _autoRecord,
                    onChanged: _toggleAutoRecord,
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.autorenew_rounded, color: Color(0xFF6C63FF)),
                    ),
                  ),
                  const Divider(color: Colors.white12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFFFF6584),
                    title: const Text('Show Notification', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    subtitle: const Text('Disable to run silently in background', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    value: _isNotificationVisible,
                    onChanged: _toggleNotification,
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.notifications_active_rounded, color: Color(0xFF6C63FF)),
                    ),
                  ),
                  const Divider(color: Colors.white12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Silence Google Dialer Warning', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    subtitle: const Text('Change default TTS Engine to VoiceLog', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    onTap: () {
                      platform.invokeMethod('openTTSSettings');
                    },
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white54, size: 16),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.record_voice_over_rounded, color: Color(0xFF6C63FF)),
                    ),
                  ),
                  const Divider(color: Colors.white12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Enable Call Audio Access', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    subtitle: const Text('Enable Accessibility Service for high-quality audio', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    onTap: () {
                      platform.invokeMethod('openAccessibilitySettings');
                    },
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white54, size: 16),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.settings_accessibility_rounded, color: Color(0xFF6C63FF)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 80), // Space for bottom nav
        ],
      ),
    ),
  );
  }
}

// ---------------- RECORDINGS TAB (PLAYBACK) ----------------
class RecordingsTab extends StatefulWidget {
  const RecordingsTab({super.key});

  @override
  State<RecordingsTab> createState() => _RecordingsTabState();
}

class _RecordingsTabState extends State<RecordingsTab> {
  static const platform = MethodChannel('com.voicelog/record');
  
  List<Map<String, dynamic>> _recordings = [];
  bool _isLoading = true;
  bool _isNativeLinked = false;

  String? _playingPath;
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  Timer? _playbackTimer;

  @override
  void initState() {
    super.initState();
    _checkNativeLinked();
    _loadRecordings();
  }

  Future<void> _checkNativeLinked() async {
    try {
      final bool linked = await platform.invokeMethod('getLinkedNativeFolder');
      if (mounted) {
        setState(() {
          _isNativeLinked = linked;
        });
      }
    } catch (_) {}
  }

  Future<void> _linkNativeFolder() async {
    try {
      final bool? success = await platform.invokeMethod('linkNativeFolder');
      if (success == true) {
        _checkNativeLinked();
        _loadRecordings();
      }
    } catch (_) {}
  }

  Future<void> _unlinkNativeFolder() async {
    try {
      final bool? success = await platform.invokeMethod('unlinkNativeFolder');
      if (success == true) {
        _checkNativeLinked();
        _loadRecordings();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _stopTimer();
    platform.invokeMethod('stopPlayback');
    super.dispose();
  }

  void _startTimer() {
    _playbackTimer?.cancel();
    _playbackTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) async {
      try {
        final int pos = await platform.invokeMethod('getPlaybackPosition');
        final int dur = await platform.invokeMethod('getPlaybackDuration');
        final bool playing = await platform.invokeMethod('isPlaybackPlaying');
        if (mounted) {
          setState(() {
            _position = Duration(milliseconds: pos);
            _duration = Duration(milliseconds: dur);
            _isPlaying = playing;
          });
        }
        if (!playing && pos >= dur - 500 && dur > 0) {
          _stopPlaybackState();
        }
      } catch (_) {}
    });
  }

  void _stopTimer() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
  }

  void _stopPlaybackState() {
    _stopTimer();
    setState(() {
      _isPlaying = false;
      _position = Duration.zero;
    });
  }

  Future<void> _loadRecordings() async {
    setState(() => _isLoading = true);
    try {
      final List<dynamic> result = await platform.invokeMethod('getRecordings');
      setState(() {
        _recordings = result.map((item) => Map<String, dynamic>.from(item)).toList();
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _playPause(String path) async {
    try {
      if (_playingPath == path) {
        if (_isPlaying) {
          await platform.invokeMethod('pausePlayback');
          setState(() => _isPlaying = false);
          _stopTimer();
        } else {
          await platform.invokeMethod('playPlayback', {'path': path});
          setState(() => _isPlaying = true);
          _startTimer();
        }
      } else {
        await platform.invokeMethod('stopPlayback');
        _stopTimer();
        
        setState(() {
          _playingPath = path;
          _isPlaying = false;
          _position = Duration.zero;
          _duration = Duration.zero;
        });

        final bool success = await platform.invokeMethod('playPlayback', {'path': path});
        if (success) {
          setState(() => _isPlaying = true);
          _startTimer();
        }
      }
    } catch (_) {}
  }

  Future<void> _deleteRecording(String path) async {
    try {
      final bool deleted = await platform.invokeMethod('deleteRecording', {'path': path});
      if (deleted) {
        if (_playingPath == path) {
          await platform.invokeMethod('stopPlayback');
          _stopPlaybackState();
          _playingPath = null;
        }
        _loadRecordings();
      }
    } catch (_) {}
  }

  Future<void> _toggleImportant(String path) async {
    try {
      final String? newPath = await platform.invokeMethod('toggleImportant', {'path': path});
      if (newPath != null) {
        if (_playingPath == path) _playingPath = newPath;
        _loadRecordings();
      }
    } catch (_) {}
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Library',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    color: Colors.white,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                  onPressed: _loadRecordings,
                )
              ],
            ),
          ),
          
          // Glassmorphic Native Sync Banner
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
            child: GlassCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _isNativeLinked 
                        ? const Color(0xFFFF6584).withOpacity(0.15)
                        : const Color(0xFF6C63FF).withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isNativeLinked ? Icons.folder_shared_rounded : Icons.folder_open_rounded,
                      color: _isNativeLinked ? const Color(0xFFFF6584) : const Color(0xFF6C63FF),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isNativeLinked ? 'System Recorder Linked' : 'Link Xiaomi System Recorder',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isNativeLinked 
                            ? 'Syncing calls from native recorder folder' 
                            : 'Tap to link MIUI/sound_recorder/call_rec',
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isNativeLinked ? _unlinkNativeFolder : _linkNativeFolder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isNativeLinked ? Colors.white12 : const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    child: Text(
                      _isNativeLinked ? 'Unlink' : 'Link 📁',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF6C63FF)))
                : _recordings.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.headphones_outlined, size: 80, color: Colors.white.withOpacity(0.2)),
                            const SizedBox(height: 16),
                            const Text('No records yet', style: TextStyle(color: Colors.white54, fontSize: 16)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 100, left: 20, right: 20),
                        itemCount: _recordings.length,
                        itemBuilder: (context, index) {
                          final rec = _recordings[index];
                          final String path = rec['path'];
                          final int size = rec['size'];
                          final bool isImportant = rec['isImportant'] ?? false;
                          final int timestamp = rec['timestamp'];
                          final DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
                          final String formattedDate = DateFormat('MMM dd, yyyy').format(dateTime);
                          final String formattedTime = DateFormat('hh:mm a').format(dateTime);

                          final isCurrent = _playingPath == path;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: GlassCard(
                              padding: const EdgeInsets.all(4),
                              child: Theme(
                                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                child: ExpansionTile(
                                  initiallyExpanded: isCurrent,
                                  key: UniqueKey(),
                                  iconColor: const Color(0xFF6C63FF),
                                  collapsedIconColor: Colors.white54,
                                  leading: GestureDetector(
                                    onTap: () => _playPause(path),
                                    child: Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color: isCurrent 
                                          ? const Color(0xFFFF6584).withOpacity(0.2)
                                          : const Color(0xFF6C63FF).withOpacity(0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        isCurrent && _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                        color: isCurrent ? const Color(0xFFFF6584) : const Color(0xFF6C63FF),
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                  title: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                formattedDate,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                                              ),
                                              if (path.startsWith("content://")) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFFFF6584).withOpacity(0.2),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: const Text(
                                                    'System Rec',
                                                    style: TextStyle(
                                                      color: Color(0xFFFF6584),
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            formattedTime,
                                            style: const TextStyle(fontSize: 12, color: Colors.white54),
                                          ),
                                        ],
                                      ),
                                      TextButton.icon(
                                        icon: Icon(
                                          isImportant ? Icons.star_rounded : Icons.auto_delete_outlined,
                                          color: isImportant ? const Color(0xFFFFD700) : Colors.white54,
                                          size: 18,
                                        ),
                                        label: Text(
                                          isImportant ? "Kept Forever" : "Deletes in 30d",
                                          style: TextStyle(
                                            color: isImportant ? const Color(0xFFFFD700) : Colors.white54,
                                            fontSize: 12,
                                          ),
                                        ),
                                        onPressed: () => _toggleImportant(path),
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                          backgroundColor: isImportant ? const Color(0xFFFFD700).withOpacity(0.1) : Colors.white10,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  children: [
                                    if (isCurrent)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                                        child: Column(
                                          children: [
                                            SliderTheme(
                                              data: SliderThemeData(
                                                trackHeight: 4,
                                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                                                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                                              ),
                                              child: Slider(
                                                activeColor: const Color(0xFFFF6584),
                                                inactiveColor: Colors.white12,
                                                value: _position.inMilliseconds.toDouble(),
                                                max: _duration.inMilliseconds.toDouble() > 0
                                                    ? _duration.inMilliseconds.toDouble()
                                                    : 1.0,
                                                onChanged: (value) async {
                                                  await platform.invokeMethod('seekPlayback', {'position': value.toInt()});
                                                  setState(() => _position = Duration(milliseconds: value.toInt()));
                                                },
                                              ),
                                            ),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(_formatDuration(_position), style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                                Text(_formatDuration(_duration), style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.end,
                                              children: [
                                                Text(
                                                  '${(size / (1024 * 1024)).toStringAsFixed(2)} MB',
                                                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                                                ),
                                                const Spacer(),
                                                IconButton(
                                                  icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF4B4B)),
                                                  onPressed: () => _deleteRecording(path),
                                                ),
                                              ],
                                            )
                                          ],
                                        ),
                                      )
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
