import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/instructor_group.dart';
import '../../../models/profile.dart';
import '../../../models/time_slots.dart';
import '../../../providers/current_session_provider.dart';
import '../../../providers/rooms.dart';

class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentSessionAsync = ref.watch(currentSessionProvider);
    final roomsAsync = ref.watch(allRoomsMapProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Attendance Overview',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 24),

          // Current/Upcoming Session Card
          currentSessionAsync.when(
            data: (sessionState) {
              final roomsMap = roomsAsync.value ?? const <String, String>{};

              if (sessionState.hasCurrentSession) {
                // Show current active session
                return _CurrentSessionCard(
                  session: sessionState.currentSession!,
                  roomsMap: roomsMap,
                  group: sessionState.currentSessionGroup,
                  attendanceData: sessionState.attendanceData,
                );
              } else if (sessionState.hasUpcomingSession) {
                // Show upcoming session with timer
                return _UpcomingSessionCard(
                  session: sessionState.upcomingSession!,
                  roomsMap: roomsMap,
                  timeUntilStart: sessionState.timeUntilStart!,
                  onTimerExpired: () {
                    // Refresh provider to show current session
                    ref.invalidate(currentSessionProvider);
                  },
                );
              } else {
                // No current or upcoming sessions
                return _NoSessionCard();
              }
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(48),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Error loading sessions: $err',
                  style: const TextStyle(color: AppTheme.danger),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Student list - only show if there's a current session
          currentSessionAsync.when(
            data: (sessionState) {
              if (!sessionState.hasCurrentSession ||
                  sessionState.currentSessionGroup == null) {
                return const SizedBox.shrink();
              }
              final students = sessionState.currentSessionGroup!.students;
              final attendanceData = sessionState.attendanceData;
              final presentCount = students.where((s) {
                final attended = attendanceData[s.id.toString()];
                return attended != null && attended != false;
              }).length;

              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Student Attendance',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDark,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.successLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$presentCount/${students.length} Present',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (students.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'No students in this group',
                            style: TextStyle(
                              color: AppTheme.textMedium,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                    else
                      ...students.map((student) => _StudentRow(
                            student: student,
                            attendedValue: attendanceData[student.id.toString()],
                          )),
                  ],
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _SessionStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SessionStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.primaryLight,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppTheme.primary, size: 18),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textMedium,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StudentRow extends StatelessWidget {
  final Profile student;
  final dynamic attendedValue;

  const _StudentRow({
    required this.student,
    required this.attendedValue,
  });

  @override
  Widget build(BuildContext context) {
    final bool isPresent = attendedValue != null && attendedValue != false;
    String timeStr = '';
    if (isPresent && attendedValue is String) {
      try {
        final parsed = DateTime.parse(attendedValue).toLocal();
        timeStr = ' at ${TimeOfDay.fromDateTime(parsed).format(context)}';
      } catch (_) {}
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: isPresent ? AppTheme.success : AppTheme.error,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.name ?? 'Unknown',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textDark,
                    ),
                  ),
                  Text(
                    'ID: ${student.id}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMedium,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: isPresent
                    ? AppTheme.successLight
                    : AppTheme.errorLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isPresent ? 'Present $timeStr' : 'Absent',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isPresent ? AppTheme.success : AppTheme.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrentSessionCard extends ConsumerWidget {
  final Map<String, dynamic> session;
  final Map<String, String> roomsMap;
  final InstructorGroup? group;
  final Map<String, dynamic> attendanceData;

  const _CurrentSessionCard({
    required this.session,
    required this.roomsMap,
    required this.group,
    required this.attendanceData,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomId = session['roomId']?.toString() ?? '';
    final roomName = roomsMap[roomId] ?? 'Unknown Room';
    final slot = session['_slot'] as TimeSlot?;

    final startTimeStr = slot != null
        ? TimeOfDay.fromDateTime(slot.start).format(context)
        : '--:--';
    final endTimeStr = slot != null
        ? TimeOfDay.fromDateTime(slot.end).format(context)
        : '--:--';

    final students = group?.students ?? [];
    final presentCount = students.where((s) {
      final attended = attendanceData[s.id.toString()];
      return attended != null && attended != false;
    }).length;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.successLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.play_circle_outline_rounded,
                  color: AppTheme.success,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'Current Session',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.successLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Session Active',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _SessionStat(
                icon: Icons.location_on_outlined,
                label: 'Classroom',
                value: roomName,
              ),
              const SizedBox(width: 32),
              _SessionStat(
                icon: Icons.access_time_outlined,
                label: 'Time',
                value: '$startTimeStr - $endTimeStr',
              ),
              const SizedBox(width: 32),
              _SessionStat(
                icon: Icons.people_outline,
                label: 'Students Present',
                value: '$presentCount/${students.length}',
              ),
            ],
          ),
          if (group != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Group: ${group!.name}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.primary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 20),
          _DeviceControlSection(roomId: roomId),
        ],
      ),
    );
  }
}

class _DeviceControlSection extends ConsumerWidget {
  final String roomId;

  const _DeviceControlSection({required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final relayStateAsync = ref.watch(roomRelayStateProvider(roomId));

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.primaryLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.electric_bolt_rounded,
            color: AppTheme.primary,
            size: 22,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Device Control',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
              Text(
                'Toggle classroom relay',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textMedium,
                ),
              ),
            ],
          ),
        ),
        relayStateAsync.when(
          data: (isOn) => Switch.adaptive(
            value: isOn,
            onChanged: (value) => toggleRoomRelay(roomId, value),
            activeColor: AppTheme.success,
            activeTrackColor: AppTheme.success.withValues(alpha: 0.3),
          ),
          loading: () => SizedBox(
            width: 50,
            height: 30,
            child: Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          error: (_, __) => Icon(
            Icons.error_outline,
            color: AppTheme.error,
            size: 24,
          ),
        ),
      ],
    );
  }
}

class _UpcomingSessionCard extends StatefulWidget {
  final Map<String, dynamic> session;
  final Map<String, String> roomsMap;
  final Duration timeUntilStart;
  final VoidCallback onTimerExpired;

  const _UpcomingSessionCard({
    required this.session,
    required this.roomsMap,
    required this.timeUntilStart,
    required this.onTimerExpired,
  });

  @override
  State<_UpcomingSessionCard> createState() => _UpcomingSessionCardState();
}

class _UpcomingSessionCardState extends State<_UpcomingSessionCard> {
  late Timer _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.timeUntilStart;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining.inSeconds <= 0) {
        _timer.cancel();
        widget.onTimerExpired();
        return;
      }
      setState(() {
        _remaining = _remaining - const Duration(seconds: 1);
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes.toString().padLeft(2, '0')}m ${seconds.toString().padLeft(2, '0')}s';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
    } else {
      return '${seconds}s';
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomId = widget.session['roomId']?.toString() ?? '';
    final roomName = widget.roomsMap[roomId] ?? 'Unknown Room';
    final slot = widget.session['_slot'] as TimeSlot?;

    final startTimeStr = slot != null
        ? TimeOfDay.fromDateTime(slot.start).format(context)
        : '--:--';
    final endTimeStr = slot != null
        ? TimeOfDay.fromDateTime(slot.end).format(context)
        : '--:--';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  color: AppTheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'Upcoming Session',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Starting Soon',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _SessionStat(
                icon: Icons.location_on_outlined,
                label: 'Classroom',
                value: roomName,
              ),
              const SizedBox(width: 32),
              _SessionStat(
                icon: Icons.access_time_outlined,
                label: 'Time',
                value: '$startTimeStr - $endTimeStr',
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.primary.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: AppTheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Starts in',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMedium,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDuration(_remaining),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoSessionCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.inputFill,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_busy_outlined,
              size: 40,
              color: AppTheme.textMedium,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'There is no current sessions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'No active or upcoming sessions scheduled for today.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textMedium,
            ),
          ),
        ],
      ),
    );
  }
}
