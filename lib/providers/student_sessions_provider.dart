import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/time_slots.dart';

class StudentSession {
  final String id;
  final String roomId;
  final String roomName;
  final DateTime date;
  final TimeSlot slot;
  final String? instructorName;
  final bool isActive;
  final DateTime? startTime;

  const StudentSession({
    required this.id,
    required this.roomId,
    required this.roomName,
    required this.date,
    required this.slot,
    this.instructorName,
    required this.isActive,
    this.startTime,
  });

  String get displayName {
    final startStr = TimeOfDay.fromDateTime(slot.start).formatAsString();
    final endStr = TimeOfDay.fromDateTime(slot.end).formatAsString();
    return '$roomName - $startStr to $endStr';
  }
}

extension TimeOfDayExtension on TimeOfDay {
  String formatAsString() {
    final hour = this.hour.toString().padLeft(2, '0');
    final minute = this.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

final availableStudentSessionsProvider = StreamProvider.autoDispose
    .family<List<StudentSession>, String>((ref, studentId) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      return Supabase.instance.client
          .from('groups')
          .stream(primaryKey: ['id'])
          .asyncMap((groups) async {
            // Membership is stored inside groups.student_data (json[]).
            // A student can be matched by profile id or university id.
            final groupIds = groups
                .where((g) {
                  final data = g['student_data'];
                  if (data is! List) return false;

                  return data.any((entry) {
                    if (entry is! Map) return false;
                    final studentIdInGroup = entry['id']?.toString();
                    final universityIdInGroup = entry['universityId']
                        ?.toString();
                    return studentIdInGroup == studentId ||
                        universityIdInGroup == studentId;
                  });
                })
                .map((g) => g['id'].toString())
                .toList();

            if (groupIds.isEmpty) return <StudentSession>[];

            // Fetch sessions (NOT STREAM)
            final sessions = await Supabase.instance.client
                .from('sessions')
                .select()
                .inFilter('groupId', groupIds);

            // Filter today manually
            final todaySessions = sessions.where((s) {
              final rawDate = s['date']?.toString();
              if (rawDate == null || rawDate.isEmpty) return false;
              final parsed = DateTime.tryParse(rawDate);
              if (parsed == null) return false;
              return parsed.year == today.year &&
                  parsed.month == today.month &&
                  parsed.day == today.day;
            }).toList();

            if (todaySessions.isEmpty) return <StudentSession>[];

            final availableSessions = <StudentSession>[];

            // Rooms
            final roomIds = todaySessions
                .map((s) => s['roomId'].toString())
                .toSet()
                .toList();

            final roomsData = await Supabase.instance.client
                .from('rooms')
                .select('id, name')
                .inFilter('id', roomIds);

            final roomsMap = {
              for (var r in roomsData)
                r['id'].toString(): r['name'] ?? 'Unknown Room',
            };

            // Instructors
            final instructorIds = todaySessions
                .map((s) => s['instructorId'].toString())
                .toSet()
                .toList();

            final instructorsData = await Supabase.instance.client
                .from('profiles')
                .select('id, name')
                .inFilter('id', instructorIds);

            final instructorsMap = {
              for (var i in instructorsData)
                i['id'].toString(): i['name'] ?? 'Unknown',
            };

            for (final session in todaySessions) {
              final slotId = session['slotId']?.toString();
              if (slotId == null) continue;

              final slot = timeSlots.firstWhere(
                (s) => s.index.toString() == slotId,
                orElse: () => timeSlots.first,
              );

              final slotStart = DateTime(
                now.year,
                now.month,
                now.day,
                slot.start.hour,
                slot.start.minute,
              );

              final slotEnd = DateTime(
                now.year,
                now.month,
                now.day,
                slot.end.hour,
                slot.end.minute,
              );

              final timeUntilStart = slotStart.difference(now);

              final isCurrentlyActive =
                  now.isAfter(slotStart) && now.isBefore(slotEnd);

              final startsWithin15Min =
                  timeUntilStart.inMinutes <= 15 &&
                  timeUntilStart.inMinutes >= 0;

              if (isCurrentlyActive || startsWithin15Min) {
                final roomId = session['roomId'].toString();
                final instructorId = session['instructorId'].toString();

                availableSessions.add(
                  StudentSession(
                    id: session['id'].toString(),
                    roomId: roomId,
                    roomName: roomsMap[roomId] ?? 'Unknown Room',
                    date: today,
                    slot: slot,
                    instructorName: instructorsMap[instructorId],
                    isActive: isCurrentlyActive,
                    startTime: slotStart,
                  ),
                );
              }
            }

            availableSessions.sort(
              (a, b) => a.startTime?.compareTo(b.startTime ?? now) ?? 0,
            );

            return availableSessions;
          });
    });

final studentAttendanceStatusProvider = StreamProvider.autoDispose
    .family<bool, ({String studentId, String sessionId})>((ref, params) {
      return Supabase.instance.client
          .from('sessions')
          .stream(primaryKey: ['id'])
          .eq('id', params.sessionId)
          .map((record) {
            if (record.isEmpty) return false;
            final Map row = record.first;
            final Map? allAttendance = row["attendance"];
            final dynamic attendedValue = allAttendance?[params.studentId];
            final bool isAttended = attendedValue != null && attendedValue != false;
            return isAttended;
          });
    });
