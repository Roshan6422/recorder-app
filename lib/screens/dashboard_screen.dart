import 'dart:html' as html;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../state/call_manager.dart';
import '../widgets/dialer_widget.dart';
import '../widgets/audio_visualizer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentTabIndex = 0;

  bool get _isMobile => _cachedIsMobile;
  bool _cachedIsMobile = false;

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<CallManager>();
    final screenWidth = MediaQuery.of(context).size.width;
    _cachedIsMobile = screenWidth < 768;
    
    // Auto-navigate to Dialer/Record tab if a call connects
    if (manager.callState != CallState.idle && _currentTabIndex != 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() { _currentTabIndex = 0; });
      });
    }

    if (_isMobile) {
      return _buildMobileLayout(manager);
    }
    return _buildDesktopLayout(manager);
  }

  Widget _buildMobileLayout(CallManager manager) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1219),
      body: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          child: _buildMobileTabContent(manager),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF161922),
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.06))),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTabIndex,
          onTap: (i) => setState(() { _currentTabIndex = i; }),
          backgroundColor: const Color(0xFF161922),
          selectedItemColor: Colors.teal.shade400,
          unselectedItemColor: Colors.grey.shade600,
          type: BottomNavigationBarType.fixed,
          selectedFontSize: 11,
          unselectedFontSize: 10,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.mic), label: 'Record'),
            BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Recordings'),
            BottomNavigationBarItem(icon: Icon(Icons.analytics_outlined), label: 'Analytics'),
            BottomNavigationBarItem(icon: Icon(Icons.contact_phone_outlined), label: 'Contacts'),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(CallManager manager) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1219),
      body: Row(
        children: [
          _buildSidebar(context, manager),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(28),
              child: _buildTabContent(manager),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(BuildContext context, CallManager manager) {
    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: const Color(0xFF161922),
        border: Border(right: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Column(
        children: [
          // Sidebar Header
          Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.teal.shade400, Colors.cyan.shade400],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.multitrack_audio, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'VoiceLog',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      'Call Recording Hub',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 16),
          
          // Menu Items
          Expanded(
            child: Column(
              children: [
                _buildSidebarMenuItem(0, Icons.dialpad, 'Dialer Workspace'),
                _buildSidebarMenuItem(1, Icons.history, 'Recordings Log'),
                _buildSidebarMenuItem(2, Icons.analytics_outlined, 'Call Analytics'),
                _buildSidebarMenuItem(3, Icons.contact_phone_outlined, 'Contacts Directory'),
              ],
            ),
          ),
          
          // Sidebar Footer Status Area
          if (manager.callState != CallState.idle)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.red.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.circle, color: Colors.red, size: 10),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      manager.callState == CallState.calling ? 'Calling...' : 'Recording...',
                      style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                  Text(
                    _formatDuration(manager.callSeconds),
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.mic, color: Colors.teal.shade400, size: 16),
                  const SizedBox(width: 8),
                  const Text(
                    'Microphone Ready',
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSidebarMenuItem(int index, IconData icon, String title) {
    final isSelected = _currentTabIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF1E222D) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: () {
          setState(() {
            _currentTabIndex = index;
          });
        },
        leading: Icon(
          icon,
          color: isSelected ? Colors.teal.shade400 : Colors.grey.shade400,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade400,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 14,
          ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildTabContent(CallManager manager) {
    switch (_currentTabIndex) {
      case 0:
        return _buildDialerWorkspace(manager);
      case 1:
        return _buildRecordingsRepository(manager);
      case 2:
        return _buildAnalyticsTab(manager);
      case 3:
        return _buildContactsTab(manager);
      default:
        return _buildDialerWorkspace(manager);
    }
  }

  // --- MOBILE TAB CONTENT ---
  Widget _buildMobileTabContent(CallManager manager) {
    switch (_currentTabIndex) {
      case 0:
        return _buildMobileRecordScreen(manager);
      case 1:
        return _buildRecordingsRepository(manager);
      case 2:
        return _buildAnalyticsTab(manager);
      case 3:
        return _buildMobileContactsTab(manager);
      default:
        return _buildMobileRecordScreen(manager);
    }
  }

  // --- MOBILE RECORD SCREEN (Big button for silent call recording) ---
  Widget _buildMobileRecordScreen(CallManager manager) {
    final isRecording = manager.callState != CallState.idle;
    final timerText = _formatDuration(manager.callSeconds);

    return Column(
      children: [
        // Header
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.teal.shade400, Colors.cyan.shade400]),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.multitrack_audio, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('VoiceLog', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                Text('Silent Call Recorder', style: TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Main recording area
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF161922),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.04)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!isRecording) ...[
                  // Idle state - show instructions
                  Icon(Icons.phone_in_talk, size: 48, color: Colors.teal.shade400.withOpacity(0.5)),
                  const SizedBox(height: 16),
                  const Text(
                    'Silent Call Recording',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Speaker phone on කරලා Record button එක tap කරන්න.\nSystem recorder use නොකරන නිසා announcement නෑ.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade400, height: 1.6),
                  ),
                  const SizedBox(height: 32),

                  // Big Record Button
                  GestureDetector(
                    onTap: () => manager.startCall(numberOverride: 'Speaker Recording', direction: 'incoming'),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Colors.red.shade500, Colors.red.shade700],
                        ),
                        boxShadow: [
                          BoxShadow(color: Colors.red.withOpacity(0.4), blurRadius: 24, spreadRadius: 4),
                        ],
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.mic, color: Colors.white, size: 40),
                          SizedBox(height: 4),
                          Text('REC', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Total Recordings: ${manager.filteredRecords.length}',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                  ),
                ] else ...[
                  // Active recording state
                  Text(
                    timerText,
                    style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w200, fontFamily: 'monospace', color: Colors.white, letterSpacing: 4),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.fiber_manual_record, color: Colors.red, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        manager.callState == CallState.calling ? 'Connecting...' : 'Recording...',
                        style: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Waveform
                  LiveWaveVisualizer(amplitude: manager.currentAmplitude, isMuted: manager.isMuted),
                  const SizedBox(height: 24),

                  // Category chips
                  Wrap(
                    spacing: 8,
                    children: ['General', 'Sales', 'Support', 'Personal'].map((cat) {
                      final isSelected = manager.activeCategory == cat;
                      return ChoiceChip(
                        label: Text(cat, style: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontSize: 11)),
                        selected: isSelected,
                        selectedColor: Colors.teal.shade700,
                        backgroundColor: const Color(0xFF2C3246).withOpacity(0.3),
                        onSelected: (_) => manager.updateActiveCategory(cat),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Control buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Mute
                      IconButton(
                        icon: Icon(manager.isMuted ? Icons.mic_off : Icons.mic, size: 28),
                        color: manager.isMuted ? Colors.orange : Colors.grey,
                        onPressed: () => manager.toggleMute(),
                      ),
                      const SizedBox(width: 24),
                      // Stop & Save
                      GestureDetector(
                        onTap: () => manager.endCall(),
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.red.shade600,
                            boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 16)],
                          ),
                          child: const Icon(Icons.stop, color: Colors.white, size: 36),
                        ),
                      ),
                      const SizedBox(width: 24),
                      // Discard
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 28),
                        color: Colors.grey,
                        onPressed: () => manager.endCall(discard: true),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Mobile-optimized contacts
  Widget _buildMobileContactsTab(CallManager manager) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Contacts', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.separated(
            itemCount: manager.contacts.length,
            separatorBuilder: (_, __) => const Divider(color: Colors.white10),
            itemBuilder: (context, index) {
              final c = manager.contacts[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: c.avatarColor.withOpacity(0.15),
                  child: Text(c.initials, style: TextStyle(color: c.avatarColor, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
                title: Text(c.name, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: Text(c.number, style: TextStyle(color: Colors.grey.shade400, fontSize: 11)),
                trailing: IconButton(
                  icon: Icon(Icons.phone, color: Colors.teal.shade400, size: 20),
                  onPressed: () {
                    manager.setDialerInput(c.number);
                    manager.startCall(numberOverride: c.number);
                    setState(() { _currentTabIndex = 0; });
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // --- TAB 1: DIALER & ACTIVE CALL WORKSPACE ---
  Widget _buildDialerWorkspace(CallManager manager) {
    final isInCall = manager.callState != CallState.idle;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left Column: Dialer Keypad (always visible unless screen is very small, we keep it here)
        AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: isInCall ? 0.3 : 1.0,
          child: AbsorbPointer(
            absorbing: isInCall,
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DialerWidget(),
              ],
            ),
          ),
        ),
        const SizedBox(width: 32),
        
        // Right Column: Active Call Workspace / Welcome Screen
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: const Color(0xFF161922),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.04)),
            ),
            child: isInCall 
                ? _buildActiveCallConsole(manager)
                : _buildDialerWelcomeScreen(manager),
          ),
        ),
      ],
    );
  }

  Widget _buildDialerWelcomeScreen(CallManager manager) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.phone_in_talk_outlined, size: 72, color: Colors.teal.shade400.withOpacity(0.4)),
        const SizedBox(height: 16),
        const Text(
          'Workspace Idle',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(
          'Enter a phone number on the dialer pad or choose a contact to start a virtual call with automated call recording.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade400, height: 1.5),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          children: manager.contacts.take(3).map((contact) {
            return ElevatedButton.icon(
              icon: const Icon(Icons.dialer_sip, size: 16),
              label: Text(contact.name),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2C3246).withOpacity(0.4),
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withOpacity(0.05)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                manager.setDialerInput(contact.number);
              },
            );
          }).toList(),
        )
      ],
    );
  }

  Widget _buildActiveCallConsole(CallManager manager) {
    final timerText = _formatDuration(manager.callSeconds);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Caller Metadata Details Card
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Colors.teal.withOpacity(0.2),
              child: Text(
                manager.activeContactName.substring(0, math.min(manager.activeContactName.length, 2)).toUpperCase(),
                style: TextStyle(color: Colors.teal.shade300, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    manager.activeContactName,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    manager.activeNumber,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                  ),
                ],
              ),
            ),
            // Call direction & Status Badges
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.teal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.teal.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.call_made, color: Colors.teal.shade300, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Outgoing Call',
                    style: TextStyle(color: Colors.teal.shade300, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        
        // Timer & Call State Display
        Center(
          child: Column(
            children: [
              Text(
                timerText,
                style: const TextStyle(
                  fontSize: 54,
                  fontWeight: FontWeight.w300,
                  fontFamily: 'monospace',
                  color: Colors.white,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.fiber_manual_record, color: Colors.red, size: 12),
                  const SizedBox(width: 6),
                  Text(
                    manager.callState == CallState.calling
                        ? 'Connecting...'
                        : 'REC • Call Recording Active',
                    style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Live Audio Wave Visualizer
        LiveWaveVisualizer(
          amplitude: manager.currentAmplitude,
          isMuted: manager.isMuted,
        ),
        const SizedBox(height: 28),

        // Call Metadata Editing Form (Category & Notes)
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category Chip selector
                const Text(
                  'Call Recording Tag Category',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['General', 'Sales', 'Support', 'Personal'].map((cat) {
                    final isSelected = manager.activeCategory == cat;
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        selectedColor: Colors.teal.shade700,
                        backgroundColor: const Color(0xFF2C3246).withOpacity(0.3),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.grey.shade400,
                          fontSize: 12,
                        ),
                        onSelected: (_) {
                          manager.updateActiveCategory(cat);
                        },
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // Real-time call notes text field
                const Text(
                  'Live Conversation Notes',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                TextField(
                  maxLines: 4,
                  onChanged: (val) => manager.updateActiveNotes(val),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Type meeting notes, details, or follow-up tasks discussed during this call...',
                    hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                    fillColor: const Color(0xFF1E222D).withOpacity(0.4),
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.teal.shade400),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        
        // Control Bar (Mute, Hangup, Discard)
        const Divider(color: Colors.white12, height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Mute Button
            OutlinedButton.icon(
              icon: Icon(manager.isMuted ? Icons.mic_off : Icons.mic, size: 18),
              label: Text(manager.isMuted ? 'Unmute' : 'Mute'),
              style: OutlinedButton.styleFrom(
                foregroundColor: manager.isMuted ? Colors.orange : Colors.grey.shade400,
                side: BorderSide(color: manager.isMuted ? Colors.orange.withOpacity(0.5) : Colors.white10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              onPressed: () => manager.toggleMute(),
            ),
            const SizedBox(width: 16),
            
            // Hang Up button
            ElevatedButton.icon(
              icon: const Icon(Icons.call_end, size: 18),
              label: const Text('End & Save Recording'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              ),
              onPressed: () => manager.endCall(),
            ),
            const SizedBox(width: 16),
            
            // Cancel Call / Discard button
            TextButton.icon(
              icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
              label: const Text('Discard', style: TextStyle(color: Colors.grey)),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: const Color(0xFF1E222D),
                    title: const Text('Discard Recording?', style: TextStyle(color: Colors.white)),
                    content: const Text('Are you sure you want to end the call and discard this audio recording?', style: TextStyle(color: Colors.grey)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel', style: TextStyle(color: Colors.white)),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          manager.endCall(discard: true);
                        },
                        child: const Text('Discard', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  // --- TAB 2: RECORDINGS REPOSITORY ---
  Widget _buildRecordingsRepository(CallManager manager) {
    final records = manager.filteredRecords;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search & Filters Header
        _buildFiltersHeader(manager),
        const SizedBox(height: 16),
        
        // Recordings Log List
        Expanded(
          child: records.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  itemCount: records.length,
                  itemBuilder: (context, index) {
                    final record = records[index];
                    return _buildRecordRecordCard(manager, record);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFiltersHeader(CallManager manager) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161922),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: Column(
        children: [
          // Row 1: Search Input
          TextField(
            onChanged: (val) => manager.updateSearch(val),
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search call recordings by caller name, number, or notes contents...',
              hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              prefixIcon: Icon(Icons.search, color: Colors.grey.shade400, size: 20),
              fillColor: const Color(0xFF1E222D).withOpacity(0.5),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 16),
          
          // Row 2: Filter selectors
          Row(
            children: [
              // Category Filter
              _buildFilterDropdown(
                label: 'Category',
                value: manager.selectedFilterCategory,
                items: ['All', 'General', 'Sales', 'Support', 'Personal'],
                onChanged: (val) {
                  if (val != null) manager.setFilterCategory(val);
                },
              ),
              const SizedBox(width: 16),
              
              // Direction Filter
              _buildFilterDropdown(
                label: 'Call Direction',
                value: manager.selectedFilterDirection,
                items: ['All', 'Incoming', 'Outgoing'],
                onChanged: (val) {
                  if (val != null) manager.setFilterDirection(val);
                },
              ),
              const SizedBox(width: 16),
              
              // Date Filter
              _buildFilterDropdown(
                label: 'Date Range',
                value: manager.selectedFilterDate,
                items: ['All', 'Today', 'Last 7 Days'],
                onChanged: (val) {
                  if (val != null) manager.setFilterDate(val);
                },
              ),
              const Spacer(),
              
              // Clear Filters trigger
              if (manager.searchQuery.isNotEmpty ||
                  manager.selectedFilterCategory != 'All' ||
                  manager.selectedFilterDirection != 'All' ||
                  manager.selectedFilterDate != 'All')
                TextButton(
                  onPressed: () {
                    manager.updateSearch('');
                    manager.setFilterCategory('All');
                    manager.setFilterDirection('All');
                    manager.setFilterDate('All');
                  },
                  child: const Text('Reset Filters', style: TextStyle(color: Colors.redAccent)),
                ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildFilterDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Row(
      children: [
        Text('$label: ', style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E222D),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              dropdownColor: const Color(0xFF1E222D),
              style: const TextStyle(color: Colors.white, fontSize: 13),
              icon: const Icon(Icons.arrow_drop_down, color: Colors.teal),
              items: items.map((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.audio_file_outlined, size: 54, color: Colors.grey.shade700),
          const SizedBox(height: 16),
          const Text(
            'No Call Recordings Found',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try adjusting your search filters or record a new call.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordRecordCard(CallManager manager, CallRecord record) {
    final isPlayingThis = manager.playingRecordId == record.id;
    final formattedDate = DateFormat('yyyy-MM-dd • hh:mm a').format(record.timestamp);
    final durationText = _formatDuration(record.duration.inSeconds);

    // Categories styling
    Color tagColor = Colors.teal;
    if (record.category == 'Sales') tagColor = Colors.indigo;
    if (record.category == 'Support') tagColor = Colors.cyan;
    if (record.category == 'Personal') tagColor = Colors.pink;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF161922),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPlayingThis ? Colors.teal.withOpacity(0.4) : Colors.white.withOpacity(0.04),
        ),
      ),
      child: Column(
        children: [
          // Main Info Row
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            onTap: () => manager.playRecord(record),
            leading: _buildPlaybackControlBtn(manager, record),
            title: Row(
              children: [
                Icon(
                  record.direction == 'incoming' ? Icons.call_received : Icons.call_made,
                  color: record.direction == 'incoming' ? Colors.cyan.shade300 : Colors.teal.shade300,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Text(
                  record.contactName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(width: 8),
                Text(
                  record.number,
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                ),
                const Spacer(),
                
                // Duration & Time
                Text(
                  durationText,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 16),
                Text(
                  formattedDate,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: tagColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: tagColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      record.category,
                      style: TextStyle(color: tagColor, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      record.notes,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Custom Expanded Playback Interface (only visible when this record is active)
          if (isPlayingThis)
            _buildExpandedPlaybackPanel(manager, record),
        ],
      ),
    );
  }

  Widget _buildPlaybackControlBtn(CallManager manager, CallRecord record) {
    final isPlayingThis = manager.playingRecordId == record.id;
    final isCurrentlyPlaying = isPlayingThis && manager.isPlayerPlaying;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isPlayingThis ? Colors.teal.shade500 : const Color(0xFF2C3246),
      ),
      child: Icon(
        isCurrentlyPlaying ? Icons.pause : Icons.play_arrow,
        color: Colors.white,
        size: 22,
      ),
    );
  }

  Widget _buildExpandedPlaybackPanel(CallManager manager, CallRecord record) {
    final progressVal = manager.playerDuration.inSeconds > 0
        ? manager.playerPosition.inSeconds / manager.playerDuration.inSeconds
        : 0.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      decoration: const BoxDecoration(
        color: Color(0xFF1B1E29),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(color: Colors.white10, height: 16),
          
          // SoundCloud Style Audio Wave scrub bar
          PlaybackWaveVisualizer(
            recordId: record.id,
            currentPosition: manager.playerPosition,
            totalDuration: manager.playerDuration,
            height: 45,
            onSeek: (percentage) {
              manager.seekPlayer(manager.playerDuration.inSeconds * percentage);
            },
          ),
          const SizedBox(height: 8),

          // Time details & Audio Settings row
          Row(
            children: [
              // Times
              Text(
                '${_formatDuration(manager.playerPosition.inSeconds)} / ${_formatDuration(manager.playerDuration.inSeconds)}',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontFamily: 'monospace'),
              ),
              const Spacer(),
              
              // Playback Speed dropdown
              const Text('Speed: ', style: TextStyle(color: Colors.grey, fontSize: 11)),
              DropdownButtonHideUnderline(
                child: DropdownButton<double>(
                  value: manager.playbackSpeed,
                  dropdownColor: const Color(0xFF1E222D),
                  style: const TextStyle(color: Colors.teal, fontSize: 11, fontWeight: FontWeight.bold),
                  items: [1.0, 1.25, 1.5, 2.0].map((speed) {
                    return DropdownMenuItem<double>(
                      value: speed,
                      child: Text('${speed}x'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) manager.setPlaybackSpeed(val);
                  },
                ),
              ),
              const SizedBox(width: 16),

              // Volume Icon & Slider
              Icon(Icons.volume_up, color: Colors.grey.shade400, size: 14),
              SizedBox(
                width: 80,
                child: SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 2,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                    activeTrackColor: Colors.teal.shade400,
                    inactiveTrackColor: Colors.grey.shade800,
                    thumbColor: Colors.teal.shade400,
                  ),
                  child: Slider(
                    value: manager.playbackVolume,
                    onChanged: (val) => manager.setPlaybackVolume(val),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Edit Notes & Category Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category editor
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Category', style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C3246).withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withOpacity(0.04)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: record.category,
                        dropdownColor: const Color(0xFF1E222D),
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        items: ['General', 'Sales', 'Support', 'Personal'].map((cat) {
                          return DropdownMenuItem<String>(value: cat, child: Text(cat));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) manager.updateRecordCategory(record.id, val);
                        },
                      ),
                    ),
                  )
                ],
              ),
              const SizedBox(width: 16),

              // Notes editor
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Conversation Notes', style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextFormField(
                      initialValue: record.notes,
                      maxLines: 2,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      onFieldSubmitted: (val) {
                        manager.updateRecordNotes(record.id, val);
                      },
                      onChanged: (val) {
                        // Debounced or direct update
                        manager.updateRecordNotes(record.id, val);
                      },
                      decoration: InputDecoration(
                        fillColor: const Color(0xFF2C3246).withOpacity(0.1),
                        filled: true,
                        hintText: 'Add conversation notes...',
                        contentPadding: const EdgeInsets.all(10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.white.withOpacity(0.04)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Actions panel (Download, Delete, Close player)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Export / Download Audio
              ElevatedButton.icon(
                icon: const Icon(Icons.download, size: 14),
                label: const Text('Download recording'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2C3246),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  // Direct HTML download trigger for Web Blob!
                  final anchor = html.AnchorElement(href: record.audioUrl);
                  anchor.setAttribute("download", "recording_${record.id}.webm");
                  anchor.click();
                },
              ),
              const SizedBox(width: 12),
              
              // Delete Button
              OutlinedButton.icon(
                icon: const Icon(Icons.delete, size: 14, color: Colors.redAccent),
                label: const Text('Delete Log', style: TextStyle(color: Colors.redAccent)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.redAccent.withOpacity(0.3)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 11),
                ),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: const Color(0xFF1E222D),
                      title: const Text('Confirm Deletion', style: TextStyle(color: Colors.white)),
                      content: const Text('Are you sure you want to permanently delete this call recording log?', style: TextStyle(color: Colors.grey)),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel', style: TextStyle(color: Colors.white)),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            manager.deleteRecord(record.id);
                          },
                          child: const Text('Delete', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),

              // Close player pane
              TextButton(
                onPressed: () => manager.stopPlayer(),
                child: const Text('Close Player', style: TextStyle(color: Colors.grey)),
              )
            ],
          )
        ],
      ),
    );
  }

  // --- TAB 3: CALL ANALYTICS ---
  Widget _buildAnalyticsTab(CallManager manager) {
    if (manager.totalCalls == 0) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics_outlined, size: 54, color: Colors.grey.shade700),
            const SizedBox(height: 16),
            const Text(
              'No Analytics Data Available',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Record some calls to generate analytics insights.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      );
    }

    final catCounts = manager.categoryCounts;
    final total = manager.totalCalls;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section 1: KPI Cards
          Row(
            children: [
              _buildKpiCard('Total Call Logs', total.toString(), Icons.phone_in_talk, Colors.teal),
              const SizedBox(width: 16),
              _buildKpiCard('Recording Duration', manager.totalDurationFormatted, Icons.timelapse, Colors.cyan),
              const SizedBox(width: 16),
              _buildKpiCard('Outgoing Ratio', '${((manager.outgoingCallsCount / total) * 100).toInt()}%', Icons.call_made, Colors.indigo),
              const SizedBox(width: 16),
              _buildKpiCard('Incoming Ratio', '${((manager.incomingCallsCount / total) * 100).toInt()}%', Icons.call_received, Colors.purple),
            ],
          ),
          const SizedBox(height: 24),
          
          // Section 2: Charts Panel
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pie Chart: Category distribution
              Expanded(
                flex: 4,
                child: Container(
                  height: 350,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161922),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.04)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Category Distribution',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: PieChart(
                                PieChartData(
                                  sectionsSpace: 4,
                                  centerSpaceRadius: 50,
                                  sections: catCounts.entries.map((entry) {
                                    final cat = entry.key;
                                    final val = entry.value.toDouble();
                                    
                                    Color c = Colors.teal;
                                    if (cat == 'Sales') c = Colors.indigo;
                                    if (cat == 'Support') c = Colors.cyan;
                                    if (cat == 'Personal') c = Colors.pink;

                                    return PieChartSectionData(
                                      color: c,
                                      value: val,
                                      title: val > 0 ? '${val.toInt()}' : '',
                                      radius: 40,
                                      titleStyle: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            // Legend
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: catCounts.entries.map((entry) {
                                final cat = entry.key;
                                final val = entry.value;
                                
                                Color c = Colors.teal;
                                if (cat == 'Sales') c = Colors.indigo;
                                if (cat == 'Support') c = Colors.cyan;
                                if (cat == 'Personal') c = Colors.pink;

                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 12,
                                        height: 12,
                                        decoration: BoxDecoration(shape: BoxShape.circle, color: c),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$cat ($val)',
                                        style: const TextStyle(color: Colors.white, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            )
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),

              // Bar Chart: Daily Call Activity
              Expanded(
                flex: 6,
                child: Container(
                  height: 350,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161922),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.04)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Weekly Call Ingestion Volume',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 24),
                      Expanded(
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: 10,
                            barTouchData: BarTouchData(enabled: true),
                            titlesData: FlTitlesData(
                              show: true,
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (val, meta) {
                                    switch (val.toInt()) {
                                      case 0: return const Text('Mon', style: TextStyle(color: Colors.grey, fontSize: 10));
                                      case 1: return const Text('Tue', style: TextStyle(color: Colors.grey, fontSize: 10));
                                      case 2: return const Text('Wed', style: TextStyle(color: Colors.grey, fontSize: 10));
                                      case 3: return const Text('Thu', style: TextStyle(color: Colors.grey, fontSize: 10));
                                      case 4: return const Text('Fri', style: TextStyle(color: Colors.grey, fontSize: 10));
                                      case 5: return const Text('Sat', style: TextStyle(color: Colors.grey, fontSize: 10));
                                      case 6: return const Text('Sun', style: TextStyle(color: Colors.grey, fontSize: 10));
                                      default: return const Text('');
                                    }
                                  },
                                ),
                              ),
                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            barGroups: [
                              _buildBarGroup(0, 4),
                              _buildBarGroup(1, 3),
                              _buildBarGroup(2, 6),
                              _buildBarGroup(3, 5),
                              _buildBarGroup(4, 8),
                              _buildBarGroup(5, 2),
                              _buildBarGroup(6, 1),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  BarChartGroupData _buildBarGroup(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Colors.teal.shade500, Colors.cyan.shade400],
          ),
          width: 14,
          borderRadius: BorderRadius.circular(4),
        )
      ],
    );
  }

  Widget _buildKpiCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF161922),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.04)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  // --- TAB 4: CONTACTS DIRECTORY ---
  Widget _buildContactsTab(CallManager manager) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Smart Contacts Directory',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        const SizedBox(height: 8),
        Text(
          'Quickly dial and start call recording with any of the team members or support hotlines below.',
          style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
        ),
        const SizedBox(height: 24),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF161922),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.04)),
            ),
            child: ListView.separated(
              padding: const EdgeInsets.all(8),
              itemCount: manager.contacts.length,
              separatorBuilder: (context, index) => const Divider(color: Colors.white10),
              itemBuilder: (context, index) {
                final contact = manager.contacts[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: CircleAvatar(
                    radius: 22,
                    backgroundColor: contact.avatarColor.withOpacity(0.15),
                    child: Text(
                      contact.initials,
                      style: TextStyle(color: contact.avatarColor, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                  title: Text(
                    contact.name,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  subtitle: Text(
                    contact.number,
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                  ),
                  trailing: ElevatedButton.icon(
                    icon: const Icon(Icons.phone, size: 14),
                    label: const Text('Call & Record'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal.shade600,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      manager.setDialerInput(contact.number);
                      manager.startCall(numberOverride: contact.number);
                      setState(() {
                        _currentTabIndex = 0; // Switch to Dialer Workspace
                      });
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // Duration formatting utility helper (seconds -> mm:ss)
  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
