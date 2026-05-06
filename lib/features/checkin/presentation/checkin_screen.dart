import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../providers/checkin_provider.dart';

class CheckInScreen extends ConsumerStatefulWidget {
  const CheckInScreen({super.key});

  @override
  ConsumerState<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends ConsumerState<CheckInScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _manualController = TextEditingController();
  final TextEditingController _mockScanController = TextEditingController();
  bool _isScannerActive = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _manualController.dispose();
    _mockScanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final checkInState = ref.watch(checkInProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Tab Selector
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.black.withOpacity(0.04),
              borderRadius: BorderRadius.circular(30),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF0EA5E9)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.qr_code_scanner_rounded, size: 16),
                      SizedBox(width: 8),
                      Text('QR Scanner'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.keyboard_rounded, size: 16),
                      SizedBox(width: 8),
                      Text('Manual Entry'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Tabs Content
        Expanded(
          child: TabBarView(
            controller: _tabController,
            physics: const NeverScrollableScrollPhysics(), // Prevent conflict with scanner swipes
            children: [
              _buildQRScannerTab(isDark),
              _buildManualEntryTab(checkInState, isDark),
            ],
          ),
        ),
      ],
    );
  }

  // 1. QR SCANNER TAB WITH MOCK INPUT SUPPORT
  Widget _buildQRScannerTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Elegant Laser Scanner Viewport
          Container(
            height: 240,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.12), width: 1),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Actual MobileScanner (Runs on physical device, safe fallback)
                  if (_isScannerActive)
                    MobileScanner(
                      controller: MobileScannerController(
                        detectionSpeed: DetectionSpeed.noDuplicates,
                      ),
                      onDetect: (capture) {
                        final List<Barcode> barcodes = capture.barcodes;
                        if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                          final String rawCode = barcodes.first.rawValue!;
                          _handleScannedCode(rawCode);
                        }
                      },
                      errorBuilder: (context, error) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.camera_alt_rounded, color: Colors.white.withOpacity(0.3), size: 40),
                              const SizedBox(height: 10),
                              Text(
                                'Camera inactive/waiting',
                                style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                  // Fancy Animated Scan Overlay Target (Laser Line)
                  const _ScannerLaserOverlay(),

                  // Focus corners
                  Positioned(
                    top: 20,
                    left: 20,
                    child: Icon(Icons.qr_code_2_rounded, color: Colors.white.withOpacity(0.25), size: 30),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // High Testability: Mock QR Scan Input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.3 : 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.smart_toy_rounded, color: Color(0xFF0EA5E9), size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Simulator / Desk Testing Hub',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'No camera available? Type a valid participant ticket code (e.g. "VIP-1001", "REG-2001") to mock a physical QR Scan.',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _mockScanController,
                        decoration: const InputDecoration(
                          hintText: 'Enter code to mock scan...',
                          contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          hintStyle: TextStyle(fontSize: 12),
                        ),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        textCapitalization: TextCapitalization.characters,
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        if (_mockScanController.text.isNotEmpty) {
                          _handleScannedCode(_mockScanController.text);
                          _mockScanController.clear();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0EA5E9),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      child: const Text('Mock Scan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    )
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 2. MANUAL ENTRY TAB
  Widget _buildManualEntryTab(CheckInState checkInState, bool isDark) {
    // Unregistered participants to select from easily
    final unregisteredList = checkInState.participants.where((p) => !p.isCheckedIn).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Check-In Manually',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualController,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.person_search_rounded, size: 20),
                    hintText: 'Enter Participant ID or Full Name...',
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () {
                  if (_manualController.text.isNotEmpty) {
                    _handleScannedCode(_manualController.text);
                    _manualController.clear();
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  elevation: 2,
                ),
                child: const Icon(Icons.check_rounded),
              )
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Quick Check-In Tap List (Unregistered)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: unregisteredList.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.face_retouching_natural_rounded, color: Colors.grey.withOpacity(0.5), size: 40),
                        const SizedBox(height: 10),
                        const Text(
                          'No pending registrations found!',
                          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: unregisteredList.length,
                    itemBuilder: (context, index) {
                      final p = unregisteredList[index];
                      Color typeColor = Colors.grey;
                      if (p.ticketType == 'VIP') typeColor = Colors.amber;
                      if (p.ticketType == 'Staff') typeColor = Colors.purple;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? Colors.white.withOpacity(0.04) : Colors.black.withOpacity(0.04),
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                          leading: CircleAvatar(
                            backgroundColor: (p.ticketType == 'VIP' ? const Color(0xFFF59E0B) : const Color(0xFF6366F1)).withOpacity(0.1),
                            child: Icon(
                              p.ticketType == 'VIP' ? Icons.star_rounded : Icons.person_rounded,
                              color: p.ticketType == 'VIP' ? const Color(0xFFF59E0B) : const Color(0xFF6366F1),
                            ),
                          ),
                          title: Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          subtitle: Text(
                            'ID: ${p.id} • ${p.email}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: typeColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              p.ticketType,
                              style: TextStyle(color: typeColor, fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ),
                          onTap: () {
                            _handleScannedCode(p.id);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // PROCESS CHECK-IN AND LAUNCH STUNNING RESULT DIALOGUE OVERLAY
  void _handleScannedCode(String code) {
    setState(() {
      _isScannerActive = false; // Pause scanner
    });

    ref.read(checkInProvider.notifier).processCheckIn(code).then((feedback) {
      _showFeedbackDialog(feedback);
    });
  }

  void _showFeedbackDialog(CheckInFeedback feedback) {
    Color mainColor;
    IconData icon;
    String title;

    switch (feedback.status) {
      case CheckInStatus.success:
        mainColor = const Color(0xFF10B981); // Green
        icon = Icons.check_circle_rounded;
        title = 'Check-In Success!';
        break;
      case CheckInStatus.duplicate:
        mainColor = const Color(0xFFF59E0B); // Yellow
        icon = Icons.warning_rounded;
        title = 'Duplicate Ticket Alert!';
        break;
      case CheckInStatus.invalid:
        mainColor = const Color(0xFFEF4444); // Red
        icon = Icons.cancel_rounded;
        title = 'Invalid Ticket ID!';
        break;
      case CheckInStatus.overCapacity:
        mainColor = const Color(0xFFEF4444); // Red
        icon = Icons.error_rounded;
        title = 'Venue Overcapacity!';
        break;
      default:
        mainColor = Colors.grey;
        icon = Icons.help_rounded;
        title = 'Notice';
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          elevation: 16,
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pop animation-like icon
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, val, child) {
                    return Transform.scale(
                      scale: val,
                      child: child,
                    );
                  },
                  child: Icon(icon, color: mainColor, size: 70),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: mainColor,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  feedback.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, height: 1.4),
                ),
                if (feedback.participant != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF0F172A) : Colors.black.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          feedback.participant!.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ticket ID: ${feedback.participant!.id} • ${feedback.participant!.ticketType}',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      setState(() {
                        _isScannerActive = true; // Re-enable scanner
                      });
                      ref.read(checkInProvider.notifier).clearFeedback();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: mainColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: const Text(
                      'Dismiss & Resume',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// STUNNING SCANNER VIEWPORT LASER OVERLAY
class _ScannerLaserOverlay extends StatefulWidget {
  const _ScannerLaserOverlay();

  @override
  State<_ScannerLaserOverlay> createState() => _ScannerLaserOverlayState();
}

class _ScannerLaserOverlayState extends State<_ScannerLaserOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        final double slideVal = _animController.value;
        return Stack(
          children: [
            // Target Border Frame Box
            Center(
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            // Glowing Laser line sliding down and up
            Positioned(
              left: (MediaQuery.of(context).size.width - 200) / 2,
              top: 35 + (170 * slideVal),
              child: Container(
                width: 160,
                height: 3,
                decoration: const BoxDecoration(
                  color: Color(0xFFEF4444), // Laser Red
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFFEF4444),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
