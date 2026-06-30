class ReservationData {
  final int id;
  final String roomId;
  final String roomName;
  final String dateStr;
  final String startTimeStr;
  final String endTimeStr;
  final bool isUpcoming;
  final String? groupId;
  final String? groupName;

  const ReservationData({
    required this.id,
    required this.roomId,
    required this.roomName,
    required this.dateStr,
    required this.startTimeStr,
    required this.endTimeStr,
    required this.isUpcoming,
    this.groupId,
    this.groupName,
  });
}