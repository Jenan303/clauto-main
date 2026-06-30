import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/instructor_group.dart';
import '../../models/time_slots.dart';
import 'instructor_groups_provider.dart';
import 'profile.dart';

/// Represents the current session state
class CurrentSessionState {
  final Map<String, dynamic>? currentSession;
  final Map<String, dynamic>? upcomingSession;
  final Duration? timeUntilStart;
  final bool hasCurrentSession;
  final bool hasUpcomingSession;
  final InstructorGroup? currentSessionGroup;
  final Map<String, dynamic> attendanceData;

  const CurrentSessionState({
    this.currentSession,
    this.upcomingSession,
    this.timeUntilStart,
    this.hasCurrentSession = false,
    this.hasUpcomingSession = false,
    this.currentSessionGroup,
    this.attendanceData = const {},
  });

  static const empty = CurrentSessionState();
}

/// Provider that checks for current and upcoming sessions based on time
final currentSessionProvider =
    StreamProvider.autoDispose<CurrentSessionState>((ref) {
  final profile = ref.watch(profileProvider);
  final groupsAsync = ref.watch(instructorGroupsProvider);
  final groups = groupsAsync.value ?? const <InstructorGroup>[];

  if (profile == null) return Stream.value(CurrentSessionState.empty);

  return Supabase.instance.client
      .from('sessions')
      .stream(primaryKey: ['id'])
      .eq('instructorId', profile.id)
      .order('date', ascending: true)
      .map((sessions) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Filter sessions for today only
    final todaySessions = sessions.where((session) {
      final dateStr = session['date']?.toString();
      if (dateStr == null) return false;
      final sessionDate = DateTime.tryParse(dateStr);
      if (sessionDate == null) return false;
      final sessionDay =
          DateTime(sessionDate.year, sessionDate.month, sessionDate.day);
      return sessionDay.isAtSameMomentAs(today);
    }).toList();

    if (todaySessions.isEmpty) {
      return CurrentSessionState.empty;
    }

    // Find current and upcoming sessions
    Map<String, dynamic>? currentSession;
    Map<String, dynamic>? upcomingSession;
    Duration? shortestTimeUntilStart;

    for (final session in todaySessions) {
      final slotId = session['slotId']?.toString();
      if (slotId == null) continue;

      final slot = timeSlots.firstWhere(
        (s) => s.index.toString() == slotId,
        orElse: () => timeSlots.first,
      );

      final slotStart = DateTime(now.year, now.month, now.day, slot.start.hour,
          slot.start.minute);
      final slotEnd = DateTime(
          now.year, now.month, now.day, slot.end.hour, slot.end.minute);

      // Check if session is currently active
      if (now.isAfter(slotStart) && now.isBefore(slotEnd)) {
        currentSession = session;
        currentSession!['_slot'] = slot;
        break; // Found current, no need to look further
      }

      // Check if session is upcoming
      if (now.isBefore(slotStart)) {
        final timeUntil = slotStart.difference(now);
        if (shortestTimeUntilStart == null ||
            timeUntil < shortestTimeUntilStart) {
          shortestTimeUntilStart = timeUntil;
          upcomingSession = session;
          upcomingSession!['_slot'] = slot;
        }
      }
    }

    // Find group for current session and get attendance data
    InstructorGroup? currentGroup;
    Map<String, dynamic> attendanceData = {};

    if (currentSession != null) {
      final groupId = currentSession['groupId']?.toString();
      if (groupId != null) {
        currentGroup = groups.firstWhere(
          (g) => g.id == groupId,
          orElse: () => InstructorGroup(id: '', name: '', students: []),
        );
      }
      // Get attendance data from session
      final rawAttendance = currentSession['attendance'];
      if (rawAttendance is Map<String, dynamic>) {
        attendanceData = rawAttendance;
      }
    }

    return CurrentSessionState(
      currentSession: currentSession,
      upcomingSession: upcomingSession,
      timeUntilStart: shortestTimeUntilStart,
      hasCurrentSession: currentSession != null,
      hasUpcomingSession: upcomingSession != null,
      currentSessionGroup: currentGroup?.id.isNotEmpty == true ? currentGroup : null,
      attendanceData: attendanceData,
    );
  });
});
