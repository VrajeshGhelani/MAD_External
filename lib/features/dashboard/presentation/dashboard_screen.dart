import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../event/providers/event_provider.dart';
import '../providers/dashboard_provider.dart';
import '../../../core/providers/theme_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardProvider);
    final activeEvent = ref.watch(eventProvider.notifier).activeEvent;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Determine color based on crowd levels
    Color crowdColor;
    String crowdTitle;
    String crowdDesc;
    IconData crowdIcon;

    if (stats.crowdStatus == 'CRITICAL') {
      crowdColor = const Color(0xFFEF4444); // Red
      crowdTitle = 'CRITICAL (Full)';
      crowdDesc = 'Maximum capacity reached. Entry restricted.';
      crowdIcon = Icons.warning_rounded;
    } else if (stats.crowdStatus == 'MODERATE') {
      crowdColor = const Color(0xFFF59E0B); // Yellow
      crowdTitle = 'MODERATE';
      crowdDesc = 'Venue filling up. Monitor entry gates closely.';
      crowdIcon = Icons.gpp_maybe_rounded;
    } else {
      crowdColor = const Color(0xFF10B981); // Green
      crowdTitle = 'SAFE';
      crowdDesc = 'Healthy flow. Plenty of available seats.';
      crowdIcon = Icons.verified_user_rounded;
    }

    if (activeEvent == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.event_busy_rounded, size: 70, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No Event Selected',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Please go to Event Setup and activate an event.'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                // We are inside MainShell. Currently Event Setup is index 3.
                // We could let user click this to tell them what to do.
              },
              child: const Text('Go to Event Setup'),
            )
          ],
        ),
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event Title & Date Header
          Text(
            activeEvent.name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.calendar_month_rounded, size: 14, color: Color(0xFF6366F1)),
              const SizedBox(width: 6),
              Text(
                'Date: ${_formatDate(activeEvent.dateTime)}',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Core Gauge & Crowd Level Safety Banner
          _buildCrowdIndicatorGauge(stats, crowdColor, crowdTitle, crowdDesc, crowdIcon, isDark),
          const SizedBox(height: 24),

          // Stat Cards Grid
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Checked-In',
                  '${stats.checkedIn}',
                  'of ${activeEvent.maxCapacity} capacity',
                  Icons.how_to_reg_rounded,
                  const Color(0xFF10B981),
                  isDark,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  'Remaining',
                  '${stats.remainingCapacity}',
                  'spots left',
                  Icons.door_sliding_rounded,
                  stats.remainingCapacity <= 0 ? const Color(0xFFEF4444) : const Color(0xFF0EA5E9),
                  isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildStatCard(
            'Total Registered Participants',
            '${stats.totalRegistered}',
            'Registered tickets in database',
            Icons.people_alt_rounded,
            const Color(0xFF6366F1),
            isDark,
            fullWidth: true,
          ),
          const SizedBox(height: 24),

          // Synchronizer & Connectivity Hub
          _buildOfflineSyncControl(stats, ref, isDark),

          // Theme Settings Workspace
          _buildThemeSettingsControl(context, ref, isDark),
        ],
      ),
    );
  }

  Widget _buildCrowdIndicatorGauge(
    DashboardStats stats,
    Color crowdColor,
    String crowdTitle,
    String crowdDesc,
    IconData crowdIcon,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Crowd Density Monitor',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Custom Circular Gauge
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: CircularProgressIndicator(
                      value: stats.checkedInPercentage.clamp(0.0, 1.0),
                      strokeWidth: 12,
                      backgroundColor: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                      valueColor: AlwaysStoppedAnimation<Color>(crowdColor),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(stats.checkedInPercentage * 100).toInt()}%',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'OCCUPANCY',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 16),
              // Status Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: crowdColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: crowdColor.withOpacity(0.25)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(crowdIcon, color: crowdColor, size: 14),
                          const SizedBox(width: 5),
                          Text(
                            crowdTitle,
                            style: TextStyle(
                              color: crowdColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      crowdDesc,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color accentColor,
    bool isDark, {
    bool fullWidth = false,
  }) {
    final cardContent = Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accentColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Container(
      width: fullWidth ? double.infinity : null,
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
      child: cardContent,
    );
  }

  Widget _buildOfflineSyncControl(DashboardStats stats, WidgetRef ref, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: stats.isOffline
              ? const Color(0xFFF59E0B).withOpacity(0.2)
              : const Color(0xFF10B981).withOpacity(0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    stats.isOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                    color: stats.isOffline ? const Color(0xFFF59E0B) : const Color(0xFF10B981),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Offline-First Sync Engine',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              Switch(
                value: !stats.isOffline,
                onChanged: (val) {
                  ref.read(dashboardProvider.notifier).toggleOfflineMode();
                },
                activeColor: const Color(0xFF10B981),
                inactiveThumbColor: const Color(0xFFF59E0B),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            stats.isOffline
                ? 'Device is currently simulating Offline Mode. Check-ins are being stored locally in the Hive DB sync queue.'
                : 'Device is Online. Database is automatically synchronizing with the simulated server database.',
            style: TextStyle(
              fontSize: 12.5,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          const Divider(height: 24, thickness: 1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Local Sync Queue',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${stats.syncQueueLength} entries pending sync',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: stats.syncQueueLength > 0 ? const Color(0xFFF59E0B) : const Color(0xFF10B981),
                    ),
                  ),
                ],
              ),
              if (stats.syncQueueLength > 0)
                ElevatedButton.icon(
                  onPressed: stats.isOffline || stats.isSyncing
                      ? null
                      : () {
                          ref.read(dashboardProvider.notifier).triggerSync();
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    elevation: 3,
                  ),
                  icon: stats.isSyncing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.sync_rounded, size: 16),
                  label: Text(
                    stats.isSyncing ? 'Syncing...' : 'Sync Now',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 14),
                      SizedBox(width: 5),
                      Text(
                        'Database Synced',
                        style: TextStyle(
                          color: Color(0xFF10B981),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (stats.isSyncing) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(
              minHeight: 4,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    // Format Month Day, Year, e.g. "May 6, 2026"
    final List<String> months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} at ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildThemeSettingsControl(BuildContext context, WidgetRef ref, bool isDark) {
    final currentTheme = ref.watch(themeProvider);

    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.04),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedRotation(
                duration: const Duration(milliseconds: 500),
                turns: currentTheme == ThemeMode.dark ? 0.5 : 0.0,
                child: Icon(
                  currentTheme == ThemeMode.dark
                      ? Icons.dark_mode_rounded
                      : (currentTheme == ThemeMode.light
                          ? Icons.light_mode_rounded
                          : Icons.settings_brightness_rounded),
                  color: const Color(0xFF6366F1),
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Theme Settings Workspace',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Control the appearance of your CrowdCheck workspace. Choose between Light mode, dark mode, or system default.',
            style: TextStyle(
              fontSize: 12.5,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          const Divider(height: 24, thickness: 1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildThemeOption(ref, ThemeMode.light, Icons.light_mode_rounded, 'Light', currentTheme, isDark),
              _buildThemeOption(ref, ThemeMode.dark, Icons.dark_mode_rounded, 'Dark', currentTheme, isDark),
              _buildThemeOption(ref, ThemeMode.system, Icons.settings_brightness_rounded, 'System', currentTheme, isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOption(
    WidgetRef ref,
    ThemeMode mode,
    IconData icon,
    String label,
    ThemeMode currentTheme,
    bool isDark,
  ) {
    final isSelected = currentTheme == mode;
    final activeColor = const Color(0xFF6366F1);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          ref.read(themeProvider.notifier).setThemeMode(mode);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? activeColor
                : (isDark ? const Color(0xFF0F172A) : Colors.black.withOpacity(0.04)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? activeColor
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected
                    ? Colors.white
                    : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                size: 18,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? Colors.white
                      : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
