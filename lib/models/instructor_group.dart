import '../models/profile.dart';

class InstructorGroup {
  final String id;
  final String name;
  final List<Profile> students;

  const InstructorGroup({
    required this.id,
    required this.name,
    required this.students,
  });

  static InstructorGroup fromRow(Map<String, dynamic> row) {
    final id = row['id'].toString();
    final name = row['name']?.toString().trim().isNotEmpty == true
        ? row['name'].toString()
        : 'Untitled Group';

    final rawStudents = row['student_data'];
    final students = <Profile>[];
    if (rawStudents is List) {
      for (final s in rawStudents) {
        if (s is Map<String, dynamic>) {
          students.add(Profile.fromJson(s));
        } else if (s is Map) {
          students.add(
            Profile.fromJson(s.cast<String, dynamic>()),
          );
        }
      }
    }

    return InstructorGroup(id: id, name: name, students: students);
  }
}
