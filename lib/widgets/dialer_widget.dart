import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // We will configure provider in main.dart or use CallManager directly.
// Wait! Let's make sure we can import and use CallManager. We'll use CallManager via standard context.read/watch if we register it, or pass it directly to the widget.
// Passing CallManager directly, or watching it, is very standard. Let's write it to watch CallManager using standard Provider.
import '../state/call_manager.dart';

class DialerWidget extends StatelessWidget {
  const DialerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<CallManager>();
    
    // Smart Contact Search
    final searchQuery = manager.dialerInput;
    final matchedContacts = manager.contacts.where((c) {
      if (searchQuery.isEmpty) return false;
      final cleanQuery = searchQuery.replaceAll('+', '').replaceAll(' ', '');
      final cleanNum = c.number.replaceAll('+', '').replaceAll(' ', '');
      return cleanNum.contains(cleanQuery) || c.name.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();

    return Container(
      width: 340,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E222D).withOpacity(0.6),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Input Display area
          Container(
            height: 60,
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Text(
                      manager.dialerInput.isEmpty ? 'Dial a number' : manager.dialerInput,
                      style: TextStyle(
                        fontSize: manager.dialerInput.isEmpty ? 20 : 28,
                        fontWeight: FontWeight.bold,
                        color: manager.dialerInput.isEmpty ? Colors.grey.shade500 : Colors.white,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ),
                if (manager.dialerInput.isNotEmpty)
                  IconButton(
                    icon: Icon(Icons.backspace_outlined, color: Colors.grey.shade400, size: 20),
                    onPressed: () => manager.backspaceDialerInput(),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Smart Contacts Suggestion Pane
          SizedBox(
            height: matchedContacts.isNotEmpty ? 56 : 0,
            child: matchedContacts.isNotEmpty
                ? ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: matchedContacts.length,
                    itemBuilder: (context, index) {
                      final contact = matchedContacts[index];
                      return Container(
                        margin: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          avatar: CircleAvatar(
                            backgroundColor: contact.avatarColor.withOpacity(0.2),
                            child: Text(
                              contact.initials,
                              style: TextStyle(color: contact.avatarColor, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                          label: Text(
                            contact.name,
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                          backgroundColor: const Color(0xFF2C3246),
                          side: BorderSide(color: Colors.white.withOpacity(0.05)),
                          onPressed: () {
                            manager.setDialerInput(contact.number);
                          },
                        ),
                      );
                    },
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 16),

          // 3. Dialpad Grid
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildDialKey(manager, '1', ''),
                  _buildDialKey(manager, '2', 'A B C'),
                  _buildDialKey(manager, '3', 'D E F'),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildDialKey(manager, '4', 'G H I'),
                  _buildDialKey(manager, '5', 'J K L'),
                  _buildDialKey(manager, '6', 'M N O'),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildDialKey(manager, '7', 'P Q R S'),
                  _buildDialKey(manager, '8', 'T U V'),
                  _buildDialKey(manager, '9', 'W X Y Z'),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildDialKey(manager, '*', ''),
                  _buildDialKey(manager, '0', '+'),
                  _buildDialKey(manager, '#', ''),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 4. Call Action Button
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: manager.dialerInput.trim().isEmpty
                    ? [Colors.grey.shade700, Colors.grey.shade800]
                    : [const Color(0xFF10B981), Colors.teal.shade500],
              ),
              boxShadow: manager.dialerInput.trim().isEmpty
                  ? []
                  : [
                      BoxShadow(
                        color: const Color(0xFF10B981).withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: manager.dialerInput.trim().isEmpty
                    ? null
                    : () => manager.startCall(),
                customBorder: const CircleBorder(),
                child: const Icon(
                  Icons.phone,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDialKey(CallManager manager, String number, String subText) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF2C3246).withOpacity(0.4),
        border: Border.all(color: Colors.white.withOpacity(0.04)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (number == '0' && manager.dialerInput.isEmpty) {
              // Long press simulated or standard '+' addition
              manager.appendDialerInput('+');
            } else {
              manager.appendDialerInput(number);
            }
          },
          onLongPress: number == '0' ? () => manager.appendDialerInput('+') : null,
          customBorder: const CircleBorder(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                number,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              if (subText.isNotEmpty)
                Text(
                  subText,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade500,
                    letterSpacing: 1,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
