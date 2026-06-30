import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/notification.dart';
import '../../../models/time_slots.dart';
import '../../../providers/notifications_provider.dart';
import '../../../providers/profile.dart';
import '../../../providers/instructor_groups_provider.dart';

// Stream to fetch actively named classrooms
final availableRoomsStreamProvider =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      return Supabase.instance.client
          .from('rooms')
          .stream(primaryKey: ['id'])
          .map((list) {
            final validRooms = list.where((r) {
              final n = r['name'];
              return n != null && n.toString().trim().isNotEmpty;
            }).toList();
            validRooms.sort(
              (a, b) => (a['name'] as String).compareTo(b['name'] as String),
            );
            return validRooms;
          });
    });

// Stream to fetch booked session slots as a list of Strings (slot IDs)
final sessionsForDateRoomProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, compositeKey) {
      final parts = compositeKey.split('|');
      if (parts.length != 2) return Stream.value([]);

      final roomId = parts[0];
      final dateStr = parts[1];

      if (roomId.isEmpty || dateStr.isEmpty) return Stream.value([]);

      return Supabase.instance.client
          .from('sessions')
          .stream(primaryKey: ['id'])
          .order('date')
          .map((list) {
            return list
                .where((row) {
                  final rowRoomId = row['roomId']?.toString();
                  final rowDate = DateTime.tryParse(
                    row['date']?.toString() ?? '',
                  );
                  final targetDate = DateTime.tryParse(dateStr);
                  if (rowDate == null || targetDate == null) return false;
                  return rowRoomId == roomId && isSameDate(rowDate, targetDate);
                })
                .map((e) => {
                  'slotId': e['slotId'].toString(),
                  'instructorId': e['instructorId']?.toString() ?? '',
                })
                .toList();
          });
    });
 // added
final allInstructorsMapProvider =
    FutureProvider.autoDispose<Map<String, String>>((ref) async {
  final rows = await Supabase.instance.client
      .from('profiles')
      .select('id, name');
  return {
    for (final r in rows) r['id'].toString(): r['name'].toString()
  };
});


bool isSameDate(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

class ReserveClassroomScreen extends ConsumerStatefulWidget {
  const ReserveClassroomScreen({super.key});

  @override
  ConsumerState<ReserveClassroomScreen> createState() =>
      _ReserveClassroomScreenState();
}

class _ReserveClassroomScreenState
    extends ConsumerState<ReserveClassroomScreen> {
  String? _selectedRoomId;
  String? _selectedGroupId;
  DateTime? _selectedDate;
  String? _selectedSlotId;
  bool _repeatWeekly = false;  //added

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedSlotId = null; // Reset selected slot when date changes
      });
    }
  }

  Future<void> _confirmBooking() async {
    if (_selectedRoomId == null ||
        _selectedDate == null ||
        _selectedSlotId == null ||
        _selectedGroupId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select room, group, date, and time slot first.'),
        ),
      );
      return;
    }

    final roomsAsync = ref.read(availableRoomsStreamProvider);
    String roomName = _selectedRoomId!;
    if (roomsAsync.hasValue) {
      final room = roomsAsync.value!.firstWhere(
        (r) => r['id'].toString() == _selectedRoomId,
        orElse: () => {'name': _selectedRoomId},
      );
      roomName = room['name'].toString();
    }

    final groupsAsync = ref.read(instructorGroupsProvider);
    String groupName = _selectedGroupId!;
    if (groupsAsync.hasValue) {
      try {
        final group = groupsAsync.value!.firstWhere((g) => g.id == _selectedGroupId);
        groupName = group.name;
      } catch (_) {}
    }

    final slot = timeSlots.firstWhere(
      (s) => s.index.toString() == _selectedSlotId,
    );
    final formattedDate =
        '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}';
    final startTimeStr = TimeOfDay.fromDateTime(slot.start).format(context);
    final endTimeStr = TimeOfDay.fromDateTime(slot.end).format(context);
//changed
    bool repeatWeekly = false;
    final bool? confirm = await showDialog<bool>(
         context: context,
         builder: (context) {
           return StatefulBuilder(
           builder: (context, setDialogState) => AlertDialog(
               //changed

          backgroundColor: AppTheme.white,
          title: const Text(
            'Confirm Booking',
            style: TextStyle(color: AppTheme.textDark),
          ),
              
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Room: $roomName', style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 8),
              Text('Group: $groupName', style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 8),
              Text(
                'Date: $formattedDate',
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 8),
              Text(
                'Time: $startTimeStr - $endTimeStr',
                style: const TextStyle(fontSize: 15),
              ),
                 //added
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                      StatefulBuilder(
                        builder: (ctx, setSt) => Checkbox(
                           value: repeatWeekly,
                           activeColor: AppTheme.primary,
                           onChanged: (val) {
                              setDialogState(() => repeatWeekly = val ?? false);
                           },
                        ),
                     ),
               const SizedBox(width: 8),
               const Expanded(
                   child: Text(
                      'Repeat every week on the same day and time',
                         style: TextStyle(fontSize: 13, color: AppTheme.textDark),
                          ),
                        ),
                      ],
                     ),
           //added
             
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppTheme.textMedium),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: AppTheme.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Yes, Book Now'),
            ),
          ],
         ),
      );
      },
    );

    if (confirm == true) {
      _doBooking(repeatWeekly: repeatWeekly);
    }
  }

  Future<void> _doBooking({bool repeatWeekly = false}) async {
    final userId = ref.read(profileProvider)?.id;
    if (userId == null) return;
    final normalizedDate = DateTime.utc(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
    ).toIso8601String();

    try {
        //changed
       if (repeatWeekly) {
  // حجز كل أسبوع لمدة 90 يوماً
         final List<Map<String, dynamic>> records = [];
         for (int i = 0; i < 13; i++) {
            final weekDate = _selectedDate!.add(Duration(days: i * 7));
            final weekNormalized = DateTime.utc(
               weekDate.year, weekDate.month, weekDate.day,
            ).toIso8601String();
            records.add({
              'roomId': _selectedRoomId,
              'slotId': _selectedSlotId,
              'date': weekNormalized,
              'instructorId': userId,
              'groupId': _selectedGroupId,
              'recurringId': normalizedDate, // لربط الحجوزات المتكررة
             });
            }
      await Supabase.instance.client.from('sessions').insert(records);
    } else {
      await Supabase.instance.client.from('sessions').insert({
         'roomId': _selectedRoomId,
         'slotId': _selectedSlotId,
         'date': normalizedDate,
         'instructorId': userId,
         'groupId': _selectedGroupId,
        });
       }

//chabged
      NotificationService.pushNotification(
        userId: userId,
        title: 'Booking confirmed',
        body: 'Your classroom reservation has been confirmed successfully!',
        type: NotificationType.success,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking confirmed successfully!')),
        );
        setState(() {
          _selectedSlotId = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to book: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomsAsync = ref.watch(availableRoomsStreamProvider);
    final groupsAsync = ref.watch(instructorGroupsProvider);

    final String dateStr = _selectedDate != null
        ? DateTime.utc(
            _selectedDate!.year,
            _selectedDate!.month,
            _selectedDate!.day,
          ).toIso8601String()
        : '';

    final String paramKey = '${_selectedRoomId ?? ''}|$dateStr';

    final sessionsAsync = ref.watch(sessionsForDateRoomProvider(paramKey));
    final instructorsAsync = ref.watch(allInstructorsMapProvider); //added

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Classroom Reservation',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppTheme.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reserve a Classroom',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 24),

                // Select Classroom
                const _FormLabel(text: 'Select Classroom'),
                const SizedBox(height: 8),
                roomsAsync.when(
                  data: (rooms) {
                    if (rooms.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No configured classrooms available.',
                          style: TextStyle(color: AppTheme.danger),
                        ),
                      );
                    }
                    return _DropdownField<String>(
                      hint: 'Choose a classroom',
                      value: _selectedRoomId,
                      items: rooms.map((r) {
                        return DropdownMenuItem<String>(
                          value: r['id'].toString(),
                          child: Text(r['name'].toString()),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedRoomId = val;
                          _selectedSlotId = null;
                        });
                      },
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Text(
                    'Error: $e',
                    style: const TextStyle(color: AppTheme.danger),
                  ),
                ),
                const SizedBox(height: 20),

                // Select Group
                const _FormLabel(text: 'Select Group'),
                const SizedBox(height: 8),
                groupsAsync.when(
                  data: (groups) {
                    if (groups.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No groups available. Please create a group first.',
                          style: TextStyle(color: AppTheme.danger),
                        ),
                      );
                    }
                    return _DropdownField<String>(
                      hint: 'Choose a group',
                      value: _selectedGroupId,
                      items: groups.map((g) {
                        return DropdownMenuItem<String>(
                          value: g.id,
                          child: Text(g.name),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedGroupId = val;
                        });
                      },
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Text(
                    'Error: $e',
                    style: const TextStyle(color: AppTheme.danger),
                  ),
                ),
                const SizedBox(height: 20),

                // Select Date
                const _FormLabel(text: 'Select Date'),
                const SizedBox(height: 8),
                _TapField(
                  text: _selectedDate != null
                      ? '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}'
                      : '',
                  hint: 'Pick a date',
                  onTap: _pickDate,
                ),
                const SizedBox(height: 24),

                // Time Slots (Visible when Room and Date are picked)
                if (_selectedRoomId != null && _selectedDate != null) ...[
                  const _FormLabel(text: 'Available Time Slots'),
                  const SizedBox(height: 12),
                  sessionsAsync.when(
                    data: (bookedSlots) {
                       final instructorsMap = instructorsAsync.value ?? {};
                       return Wrap(
                         spacing: 12,
                         runSpacing: 12,
                         children: timeSlots.map((slot) {
                             final slotIdStr = slot.index.toString();
                             final bookedInfo = bookedSlots.firstWhere(
                               (b) => b['slotId'] == slotIdStr,
                               orElse: () => {},
                             );
                             final isBooked = bookedInfo.isNotEmpty;
                             final bookedByName = isBooked
                                  ? (instructorsMap[bookedInfo['instructorId']] ?? 'Another instructor')
                                  : '';

                            //adde
                          final now = DateTime.now();
                          final isToday = isSameDate(_selectedDate!, now);
                          final slotEndTime = DateTime(
                              _selectedDate!.year,
                              _selectedDate!.month,
                              _selectedDate!.day,
                              slot.end.hour,
                              slot.end.minute,
                                );
                          final isPast = isToday && slotEndTime.isBefore(now);

                          final isDisabled = isBooked || isPast;
                            //added
                          final isSelected = _selectedSlotId == slotIdStr;

                          final bgColor = isDisabled //changed
                              ? AppTheme.background
                              : (isSelected
                                    ? AppTheme.primaryLight
                                    : AppTheme.white);
                          final textColor = isDisabled //changed
                              ? AppTheme.textLight
                              : (isSelected
                                    ? AppTheme.primary
                                    : AppTheme.textDark);
                          final borderColor = isSelected
                              ? AppTheme.primary
                              : (isDisabled //changed
                                    ? Colors.transparent
                                    : AppTheme.border);

                                return Tooltip(
                                    message: isBooked ? 'Booked by: $bookedByName' : '',
                                    child: GestureDetector(
                                        onTap: isDisabled   //changed
                                ? null
                                : () {
                                    setState(() {
                                      _selectedSlotId = slotIdStr;
                                    });
                                  },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: bgColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: borderColor,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Text(
                                '${TimeOfDay.fromDateTime(slot.start).format(context)} - ${TimeOfDay.fromDateTime(slot.end).format(context)}',
                                style: TextStyle(
                                  color: textColor,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : (isDisabled //changed
                                            ? FontWeight.normal
                                            : FontWeight.w500),
                                  decoration: isDisabled //changed
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          ),
                          );
                        }).toList(),
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, st) => Text(
                      'Error loading slots: $e',
                      style: const TextStyle(color: AppTheme.danger),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        (_selectedRoomId != null &&
                            _selectedGroupId != null &&
                            _selectedDate != null &&
                            _selectedSlotId != null)
                        ? _confirmBooking
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary.withOpacity(0.85),
                      disabledBackgroundColor: AppTheme.border,
                      foregroundColor: AppTheme.white,
                      disabledForegroundColor: AppTheme.textLight,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Book Now',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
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

class _FormLabel extends StatelessWidget {
  final String text;

  const _FormLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.textDark,
      ),
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  final String hint;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _DropdownField({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.inputFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: const TextStyle(fontSize: 14, color: AppTheme.textLight),
          ),
          items: items,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 14, color: AppTheme.textDark),
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: AppTheme.textMedium,
          ),
        ),
      ),
    );
  }
}

class _TapField extends StatelessWidget {
  final String text;
  final String hint;
  final VoidCallback onTap;

  const _TapField({
    required this.text,
    required this.hint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.inputFill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text.isEmpty ? hint : text,
                style: TextStyle(
                  fontSize: 14,
                  color: text.isEmpty ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
            ),
            const Icon(
              Icons.calendar_today,
              size: 18,
              color: AppTheme.textMedium,
            ),
          ],
        ),
      ),
    );
  }
}
