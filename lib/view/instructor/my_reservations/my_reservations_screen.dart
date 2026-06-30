import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/instructor_group.dart';
import '../../../models/reservation.dart';
import '../../../models/time_slots.dart';
import '../../../providers/instructor_groups_provider.dart';
import '../../../providers/rooms.dart';
import '../../../providers/sessions_provider.dart';
import 'reservation_details_dialog.dart';

class MyReservationsScreen extends ConsumerWidget {
  const MyReservationsScreen({super.key});
//changed
  Future<void> _onDelete(
  BuildContext context,
  WidgetRef ref,
  int sessionId,
  String roomName,
  String? recurringId,
) async {
  bool? deleteAll;
  if (recurringId != null && recurringId.isNotEmpty) {
    deleteAll = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.white,
        title: const Text('Delete Reservation',
            style: TextStyle(color: AppTheme.textDark)),
        content: const Text(
            'This is a recurring reservation. Delete only this one or all?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textMedium)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Only This One',
                style: TextStyle(color: AppTheme.primary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger,
              foregroundColor: AppTheme.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
    if (deleteAll == null) return;
  } else {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.white,
        title: const Text('Delete Reservation',
            style: TextStyle(color: AppTheme.textDark)),
        content: Text(
            'Are you sure you want to delete your reservation for $roomName?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textMedium)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger,
              foregroundColor: AppTheme.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
  }

  try {
    if (deleteAll == true) {
      await Supabase.instance.client
          .from('sessions')
          .delete()
          .eq('recurringId', recurringId!);
    } else {
      await Supabase.instance.client
          .from('sessions')
          .delete()
          .eq('id', sessionId);
    }
    ref.invalidate(mySessionsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reservation deleted successfully')),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting reservation: $e')),
      );
    }
  }
}

//chabged
  Future<void> _showReservationDetails(
    BuildContext context,
    WidgetRef ref,
    ReservationData reservation,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => ReservationDetailsDialog(reservation: reservation),
    );

    if (result == true) {
      // Refresh sessions if changes were saved
      ref.invalidate(mySessionsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(mySessionsProvider);
    final roomsAsync = ref.watch(allRoomsMapProvider);
    final groupsAsync = ref.watch(instructorGroupsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Reservations',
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
                  'Your Classroom Reservations',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 20),
                const _TableHeader(),
                const Divider(color: AppTheme.border),

                // Content loading structure
                sessionsAsync.when(
                  data: (sessions) {
                    if (sessions.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'You have no reservations yet.',
                            style: TextStyle(color: AppTheme.textLight),
                          ),
                        ),
                      );
                    }

                    // Retrieve valid dictionary for room names or default
                    final mapRooms =
                        roomsAsync.value ?? const <String, String>{};

                    // Retrieve groups for group name lookup
                    final groups = groupsAsync.value ?? <InstructorGroup>[];
                    final groupNameMap = {
                      for (var g in groups) g.id: g.name,
                    };

                    final now = DateTime.now();

                    return Column(
                      children: sessions.map((session) {
                        final id = session['id'] as int;
                        final roomId = session['roomId']?.toString() ?? '';
                        final slotId = session['slotId']?.toString() ?? '';
                        final dateStringDB = session['date']?.toString();
                        final groupId = session['groupId']?.toString();
                        final recurringId = session['recurringId']?.toString(); //added


                        final roomName = mapRooms[roomId] ?? 'Unknown Room';
                        final groupName =
                            groupId != null ? groupNameMap[groupId] : null;

                        // Calculate slot references
                        final slot = timeSlots.firstWhere(
                          (s) => s.index.toString() == slotId,
                          orElse: () => timeSlots.first,
                        );

                        // Logical evaluation of Up/Ended state matching UTC logic stored
                        DateTime? realEndDateTime;
                        if (dateStringDB != null) {
                          final parsed = DateTime.tryParse(dateStringDB);
                          if (parsed != null) {
                            final uParsed = parsed.toUtc();
                            realEndDateTime = DateTime(
                              uParsed.year,
                              uParsed.month,
                              uParsed.day,
                              slot.end.hour,
                              slot.end.minute,
                            );
                          }
                        }

                        final isUpcoming = realEndDateTime != null
                            ? realEndDateTime.isAfter(now)
                            : false;

                        // Display formatted string
                        final displayDate = realEndDateTime != null
                            ? '${realEndDateTime.year}-${realEndDateTime.month.toString().padLeft(2, '0')}-${realEndDateTime.day.toString().padLeft(2, '0')}'
                            : 'N/A';

                        final startTimeStr = TimeOfDay.fromDateTime(
                          slot.start,
                        ).format(context);
                        final endTimeStr = TimeOfDay.fromDateTime(
                          slot.end,
                        ).format(context);

                        final rData = ReservationData(
                          id: id,
                          roomId: roomId,
                          roomName: roomName,
                          dateStr: displayDate,
                          startTimeStr: startTimeStr,
                          endTimeStr: endTimeStr,
                          isUpcoming: isUpcoming,
                          groupId: groupId,
                          groupName: groupName,
                        );

                        return _ReservationRow(
                          data: rData,
                          onDelete: () => _onDelete(context, ref, id, roomName, recurringId),
                          onTap: () => _showReservationDetails(
                              context, ref, rData),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, st) => Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        'Failed to load sessions: $err',
                        style: const TextStyle(color: AppTheme.danger),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppTheme.textDark,
    );
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text('Classroom', style: style)),
          Expanded(flex: 2, child: Text('Date', style: style)),
          Expanded(flex: 2, child: Text('Start Time', style: style)),
          Expanded(flex: 2, child: Text('End Time', style: style)),
          Expanded(flex: 2, child: Text('Status', style: style)),
          Expanded(flex: 2, child: Text('Group', style: style)),
          Expanded(flex: 1, child: Text('Actions', style: style)),
        ],
      ),
    );
  }
}

class _ReservationRow extends StatelessWidget {
  final ReservationData data;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const _ReservationRow({
    required this.data,
    required this.onDelete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 13, color: AppTheme.textDark);

    final statusText = data.isUpcoming ? 'Upcoming' : 'Ended';
    final statusColor = data.isUpcoming
        ? AppTheme.primary
        : AppTheme.textMedium;
    final statusBg = data.isUpcoming
        ? AppTheme.primaryLight
        : AppTheme.inputFill;

    final hasGroup = data.groupId != null && data.groupId!.isNotEmpty;
    final groupText = hasGroup ? 'linked' : 'not set';
    final groupColor = hasGroup ? AppTheme.success : AppTheme.danger;
    final groupBg = hasGroup
        ? AppTheme.successLight
        : AppTheme.dangerLight;

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    data.roomName,
                    style: style,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(flex: 2, child: Text(data.dateStr, style: style)),
                Expanded(flex: 2, child: Text(data.startTimeStr, style: style)),
                Expanded(flex: 2, child: Text(data.endTimeStr, style: style)),
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: groupBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          groupText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: groupColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: onDelete,
                        child: const Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: AppTheme.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(color: AppTheme.border, height: 1),
      ],
    );
  }
}
