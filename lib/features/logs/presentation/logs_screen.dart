import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/services/csv_export/csv_export_service.dart';
import '../../checkin/providers/checkin_provider.dart';
import '../../checkin/models/participant_model.dart';
import '../../event/providers/event_provider.dart';

class LogsScreen extends ConsumerStatefulWidget {
  const LogsScreen({super.key});

  @override
  ConsumerState<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends ConsumerState<LogsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final _idFormController = TextEditingController();
  final _nameFormController = TextEditingController();
  final _emailFormController = TextEditingController();
  String _selectedTicketType = 'Regular';

  @override
  void dispose() {
    _searchController.dispose();
    _idFormController.dispose();
    _nameFormController.dispose();
    _emailFormController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final checkInState = ref.watch(checkInProvider);
    final checkInNotifier = ref.read(checkInProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<ParticipantModel> list = checkInNotifier.filteredParticipants;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          // Title and Actions Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Attendance Logs',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  // Register Participant Icon Button
                  IconButton(
                    onPressed: _showRegisterBottomSheet,
                    icon: const Icon(Icons.person_add_alt_rounded, color: Color(0xFF6366F1), size: 22),
                    tooltip: 'Add Participant',
                  ),
                  // CSV Export Icon Button
                  IconButton(
                    onPressed: () => _exportAttendanceToCSV(checkInState.participants),
                    icon: const Icon(Icons.file_download_rounded, color: Color(0xFF10B981), size: 24),
                    tooltip: 'Export CSV',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search Input Bar
          TextField(
            controller: _searchController,
            onChanged: (val) {
              checkInNotifier.setSearchQuery(val);
            },
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        checkInNotifier.setSearchQuery('');
                      },
                    )
                  : null,
              hintText: 'Search by ID, name, email...',
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          const SizedBox(height: 14),

          // Filters row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('ALL', 'All', checkInState.statusFilter, isDark),
                const SizedBox(width: 8),
                _buildFilterChip('CHECKED_IN', 'Checked-In', checkInState.statusFilter, isDark),
                const SizedBox(width: 8),
                _buildFilterChip('NOT_CHECKED_IN', 'Pending', checkInState.statusFilter, isDark),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Attendance Logs List View
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined, color: Colors.grey.withOpacity(0.5), size: 50),
                        const SizedBox(height: 12),
                        Text(
                          'No logs found',
                          style: TextStyle(color: Colors.grey.withOpacity(0.8), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final p = list[index];
                      return _buildParticipantTile(p, isDark);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String filterVal, String label, String activeFilter, bool isDark) {
    final bool isSelected = activeFilter == filterVal;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          ref.read(checkInProvider.notifier).setFilter(filterVal);
        }
      },
      labelStyle: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 11.5,
        color: isSelected
            ? Colors.white
            : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
      ),
      selectedColor: const Color(0xFF6366F1),
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.black.withOpacity(0.04),
      checkmarkColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _buildParticipantTile(ParticipantModel p, bool isDark) {
    Color typeColor = Colors.grey;
    if (p.ticketType == 'VIP') typeColor = const Color(0xFFF59E0B);
    if (p.ticketType == 'Staff') typeColor = const Color(0xFF818CF8);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Stack(
          alignment: Alignment.bottomRight,
          children: [
            CircleAvatar(
              backgroundColor: (p.ticketType == 'VIP' ? const Color(0xFFF59E0B) : const Color(0xFF6366F1)).withOpacity(0.12),
              child: Icon(
                p.ticketType == 'VIP' ? Icons.star_rounded : Icons.person_rounded,
                color: p.ticketType == 'VIP' ? const Color(0xFFF59E0B) : const Color(0xFF6366F1),
              ),
            ),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: p.isCheckedIn ? const Color(0xFF10B981) : const Color(0xFF94A3B8),
                shape: BoxShape.circle,
                border: Border.all(color: isDark ? const Color(0xFF1E293B) : Colors.white, width: 2),
              ),
            ),
          ],
        ),
        title: Text(
          p.name,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 1),
            Text(
              'ID: ${p.id} • ${p.email}',
              style: const TextStyle(fontSize: 11),
            ),
            if (p.isCheckedIn && p.checkInTimestamp != null) ...[
              const SizedBox(height: 3),
              Row(
                children: [
                  const Icon(Icons.access_time_rounded, size: 10, color: Color(0xFF10B981)),
                  const SizedBox(width: 4),
                  Text(
                    _formatTimestamp(p.checkInTimestamp!),
                    style: const TextStyle(fontSize: 10, color: Color(0xFF10B981), fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ]
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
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
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ],
        ),
        onTap: () => _showParticipantProfileBottomSheet(p),
      ),
    );
  }

  // SHOW PARTICIPANT PROFILE & DYNAMIC TICKET QR GENERATION
  void _showParticipantProfileBottomSheet(ParticipantModel p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Swipe indicator bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              // Profile Header
              CircleAvatar(
                radius: 32,
                backgroundColor: (p.ticketType == 'VIP' ? const Color(0xFFF59E0B) : const Color(0xFF6366F1)).withOpacity(0.15),
                child: Icon(
                  p.ticketType == 'VIP' ? Icons.stars_rounded : Icons.person_rounded,
                  color: p.ticketType == 'VIP' ? const Color(0xFFF59E0B) : const Color(0xFF6366F1),
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                p.name,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
              ),
              Text(
                p.email,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),

              // Checked-In Status Banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: (p.isCheckedIn ? const Color(0xFF10B981) : Colors.grey).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: (p.isCheckedIn ? const Color(0xFF10B981) : Colors.grey).withOpacity(0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      p.isCheckedIn ? Icons.verified_rounded : Icons.pending_rounded,
                      color: p.isCheckedIn ? const Color(0xFF10B981) : Colors.grey,
                      size: 15,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      p.isCheckedIn ? 'Checked-In Successful' : 'Check-In Pending',
                      style: TextStyle(
                        color: p.isCheckedIn ? const Color(0xFF10B981) : Colors.grey,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Participant Ticket details & QR Code Fulfills "QR generation for participants"
              const Text(
                'Participant Entry Ticket QR',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : Colors.black.withOpacity(0.02),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.withOpacity(0.12)),
                ),
                child: Column(
                  children: [
                    QrImageView(
                      data: p.id,
                      version: QrVersions.auto,
                      size: 160.0,
                      gapless: false,
                      foregroundColor: isDark ? Colors.white : Colors.black,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'TICKET ID: ${p.id}',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1),
                    ),
                    Text(
                      'Scan this code at the gate to check-in',
                      style: TextStyle(fontSize: 11, color: Colors.grey.withOpacity(0.8)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Close Button
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Close Details', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // EXPORT CSV ACTION - Fulfills "Export attendance as CSV"
  Future<void> _exportAttendanceToCSV(List<ParticipantModel> participants) async {
    await CsvExportService.export(context, participants);
  }

  // MANUAL REGISTER NEW PARTICIPANT DIALOGUE
  void _showRegisterBottomSheet() {
    _idFormController.clear();
    _nameFormController.clear();
    _emailFormController.clear();
    _selectedTicketType = 'Regular';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Add New Participant',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _idFormController,
                    decoration: const InputDecoration(
                      labelText: 'Ticket ID (e.g. REG-2015)',
                      prefixIcon: Icon(Icons.tag_rounded),
                    ),
                    textCapitalization: TextCapitalization.characters,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameFormController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.badge_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailFormController,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email_rounded),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  const Text('Ticket Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildTicketTypeOption(setModalState, 'Regular', Colors.indigo),
                      const SizedBox(width: 12),
                      _buildTicketTypeOption(setModalState, 'VIP', Colors.amber),
                      const SizedBox(width: 12),
                      _buildTicketTypeOption(setModalState, 'Staff', Colors.purple),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_idFormController.text.isNotEmpty && _nameFormController.text.isNotEmpty) {
                          ref.read(checkInProvider.notifier).registerNewParticipant(
                            _idFormController.text,
                            _nameFormController.text,
                            _emailFormController.text,
                            _selectedTicketType,
                          );
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Participant successfully registered!'),
                              backgroundColor: Color(0xFF10B981),
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please fill out Ticket ID and Name.'),
                              backgroundColor: Color(0xFFEF4444),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Add to Event', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTicketTypeOption(StateSetter setModalState, String type, Color color) {
    final isSelected = _selectedTicketType == type;

    return Expanded(
      child: InkWell(
        onTap: () {
          setModalState(() {
            _selectedTicketType = type;
          });
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? color : Colors.grey.withOpacity(0.2),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                type == 'VIP' ? Icons.star_rounded : Icons.person_rounded,
                color: isSelected ? color : Colors.grey,
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                type,
                style: TextStyle(
                  color: isSelected ? color : Colors.grey,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} ${dt.hour >= 12 ? 'PM' : 'AM'}';
  }
}
