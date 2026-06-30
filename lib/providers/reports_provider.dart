import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/instructor_group.dart';
import 'instructor_groups_provider.dart';
import 'profile.dart';

class ReportStudentRecord {
  final String id;
  final String name;
  final bool isPresent;
  final DateTime? scanTime;

  const ReportStudentRecord({
    required this.id,
    required this.name,
    required this.isPresent,
    this.scanTime,
  });
}

/// Represents an attendance report for a session
class AttendanceReport {
  final String sessionId;
  final String roomId;
  final String roomName;
  final DateTime date;
  final int slotId;
  final List<ReportStudentRecord> students;
  final String? groupName;

  const AttendanceReport({
    required this.sessionId,
    required this.roomId,
    required this.roomName,
    required this.date,
    required this.slotId,
    required this.students,
    this.groupName,
  });

  int get presentCount => students.where((s) => s.isPresent).length;

  int get absentCount => students.where((s) => !s.isPresent).length;

  int get totalCount => students.length;
}

/// Provider to fetch attendance report for a specific room and date
final attendanceReportProvider = FutureProvider.family
    .autoDispose<AttendanceReport?, ({String roomId, DateTime date, int slotId})>((
      ref,
      params,
    ) async {
      final profile = ref.read(profileProvider);
      final groupsAsync = ref.watch(instructorGroupsProvider);
      final groups = groupsAsync.value ?? const <InstructorGroup>[];

      if (profile == null) return null;

      final dateStr =
          '${params.date.year}-${params.date.month.toString().padLeft(2, '0')}-${params.date.day.toString().padLeft(2, '0')}';

      // Fetch sessions for this instructor, room, and date
      final sessions = await Supabase.instance.client
          .from('sessions')
          .select()
          .eq('instructorId', profile.id)
          .eq('roomId', params.roomId)
          .eq('date', dateStr)
          .eq('slotId', params.slotId);

      if (sessions.isEmpty) {
        return null;
      }

      // Get the first session (should typically be one per room/date)
      final session = sessions.first;
      final sessionId = session['id'].toString();
      final groupId = session['groupId']?.toString();
      final slotId = int.tryParse(session['slotId']?.toString() ?? '0') ?? 0;

      // Get attendance data from session
      final attendanceMap =
          session['attendance'] as Map<String, dynamic>? ?? {};

      // Find the group to get student list
      InstructorGroup? group;
      if (groupId != null) {
        group = groups.firstWhere(
          (g) => g.id == groupId,
          orElse: () => InstructorGroup(id: '', name: '', students: []),
        );
      }

      // Build student records
      final List<ReportStudentRecord> students = [];

      if (group != null && group.id.isNotEmpty) {
        // Use group students as the base list
        for (final student in group.students) {

          final studentId = student.id.toString();
          final studentUniversityId = student.universityId.toString();
          final attendanceEntry = attendanceMap[studentId];
          final attended = attendanceEntry != null && 
                 attendanceEntry != false && 
                 attendanceEntry != 'false';


          DateTime? scanTime;
          if (attended && attendanceEntry is String) {
            scanTime = DateTime.tryParse(attendanceEntry)?.toLocal();
          } else if (attendanceEntry is Map<String, dynamic>) {
            final timeStr = attendanceEntry['time']?.toString();
            if (timeStr != null) {
              scanTime = DateTime.tryParse(timeStr)?.toLocal();
            }
          }

          students.add(
            ReportStudentRecord(
              id: studentUniversityId,
              name: student.name ?? 'Unknown',
              isPresent: attended,
              scanTime: scanTime,
            ),
          );
        }
      } else {
        // No group linked - just show attendees from attendance map
        for (final entry in attendanceMap.entries) {
          final studentId = entry.key;
          final attended = entry.value != null && entry.value != false;

          DateTime? scanTime;
          if (attended && entry.value is String) {
            scanTime = DateTime.tryParse(entry.value)?.toLocal();
          } else if (entry.value is Map<String, dynamic>) {
            final timeStr = entry.value['time']?.toString();
            if (timeStr != null) {
              scanTime = DateTime.tryParse(timeStr)?.toLocal();
            }
          }

          students.add(
            ReportStudentRecord(
              id: studentId,
              name: 'Student $studentId', // Fallback name
              isPresent: attended,
              scanTime: scanTime,
            ),
          );
        }
      }

      // Get room name
      final roomData = await Supabase.instance.client
          .from('rooms')
          .select('name')
          .eq('id', params.roomId)
          .maybeSingle();

      final roomName = roomData?['name']?.toString() ?? 'Unknown Room';

      return AttendanceReport(
        sessionId: sessionId,
        roomId: params.roomId,
        roomName: roomName,
        date: params.date,
        slotId: slotId,
        students: students,
        groupName: group?.name,
      );
    });
