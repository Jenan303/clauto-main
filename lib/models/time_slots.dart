List<TimeSlot> timeSlots = [
  TimeSlot(index: 0, start: dt(8, 0),  end: dt(9, 40)),
  TimeSlot(index: 1, start: dt(10, 0), end: dt(11, 40)),
  TimeSlot(index: 2, start: dt(12, 0), end: dt(13, 40)),
  TimeSlot(index: 3, start: dt(14, 0), end: dt(15, 40)),
];

DateTime dt(int hour, int minute) {
  return DateTime(2023, 10, 1, hour, minute);
}

class TimeSlot {
  final int index;
  final DateTime start;
  final DateTime end;

  TimeSlot({required this.index, required this.start, required this.end});
}
