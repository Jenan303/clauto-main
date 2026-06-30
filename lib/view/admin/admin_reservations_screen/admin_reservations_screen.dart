import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/time_slots.dart';
import '../../../providers/rooms.dart';

// Provider يجلب كل الحجوزات (بدون فلتر على المستخدم)
final allSessionsProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return Supabase.instance.client
      .from('sessions')
      .stream(primaryKey: ['id']).order('date', ascending: false);
});

final allInstructorsMapProvider =
    FutureProvider.autoDispose<Map<String, String>>((ref) async {
  final rows = await Supabase.instance.client
      .from('profiles')
      .select('id, name');
  return {
    for (final r in rows) r['id'].toString(): r['name'].toString()
  };
});


class AdminReservationsScreen extends ConsumerWidget {
  const AdminReservationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(allSessionsProvider);
    final roomsAsync = ref.watch(allRoomsMapProvider);
    final instructorsAsync = ref.watch(allInstructorsMapProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'All Reservations',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Classroom Reservations',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 20),
                // Table Header
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(flex: 3, child: Text('Classroom', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark))),
                      Expanded(flex: 2, child: Text('Date', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark))),
                      Expanded(flex: 2, child: Text('Start Time', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark))),
                      Expanded(flex: 2, child: Text('End Time', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark))),
                      Expanded(flex: 2, child: Text('Instructor', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark))),
                      Expanded(flex: 2, child: Text('Status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark))),
                    ],
                  ),
                ),
                const Divider(color: AppTheme.border),
                sessionsAsync.when(
                  data: (sessions) {
                    if (sessions.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text('No reservations found.', style: TextStyle(color: AppTheme.textLight)),
                        ),
                      );
                    }
                    final mapRooms = roomsAsync.value ?? const <String, String>{};
                    final mapInstructors = instructorsAsync.value ?? const <String, String>{};
                    final now = DateTime.now();

                    return Column(
                      children: sessions.map((session) {
                        final roomId = session['roomId']?.toString() ?? '';
                        final instructorId = session['instructorId']?.toString() ?? '';
                        final instructorName = mapInstructors[instructorId] ?? 'Unknown';
                        final slotId = session['slotId']?.toString() ?? '';
                        final dateStringDB = session['date']?.toString();
                        final roomName = mapRooms[roomId] ?? 'Unknown Room';

                        final slot = timeSlots.firstWhere(
                          (s) => s.index.toString() == slotId,
                          orElse: () => timeSlots.first,
                        );

                        DateTime? realEndDateTime;
                        if (dateStringDB != null) {
                          final parsed = DateTime.tryParse(dateStringDB);
                          if (parsed != null) {
                            final uParsed = parsed.toUtc();
                            realEndDateTime = DateTime(uParsed.year, uParsed.month, uParsed.day, slot.end.hour, slot.end.minute);
                          }
                        }

                        final isUpcoming = realEndDateTime != null ? realEndDateTime.isAfter(now) : false;
                        final displayDate = realEndDateTime != null
                            ? '${realEndDateTime.year}-${realEndDateTime.month.toString().padLeft(2, '0')}-${realEndDateTime.day.toString().padLeft(2, '0')}'
                            : 'N/A';

                        final startTimeStr = TimeOfDay.fromDateTime(slot.start).format(context);
                        final endTimeStr = TimeOfDay.fromDateTime(slot.end).format(context);
                        final statusText = isUpcoming ? 'Upcoming' : 'Ended';
                        final statusColor = isUpcoming ? AppTheme.primary : AppTheme.textMedium;
                        final statusBg = isUpcoming ? AppTheme.primaryLight : AppTheme.inputFill;

                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  Expanded(flex: 3, child: Text(roomName, style: const TextStyle(fontSize: 13, color: AppTheme.textDark), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  Expanded(flex: 2, child: Text(displayDate, style: const TextStyle(fontSize: 13, color: AppTheme.textDark))),
                                  Expanded(flex: 2, child: Text(startTimeStr, style: const TextStyle(fontSize: 13, color: AppTheme.textDark))),
                                  Expanded(flex: 2, child: Text(endTimeStr, style: const TextStyle(fontSize: 13, color: AppTheme.textDark))),
                                  Expanded(
                                       flex: 2,
                                       child: Text(instructorName, style: const TextStyle(fontSize: 13, color: AppTheme.textDark)),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(6)),
                                      child: Text(statusText, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: statusColor)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(color: AppTheme.border, height: 1),
                          ],
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator())),
                  error: (err, st) => Padding(padding: const EdgeInsets.all(32), child: Text('Error: $err', style: const TextStyle(color: AppTheme.danger))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
