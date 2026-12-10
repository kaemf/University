/// Academic group entry parsed from `/schedule/group/list`.
class GroupInfo {
  final int id;
  final String name;
  final String faculty;
  final String course;

  const GroupInfo({
    required this.id,
    required this.name,
    this.faculty = '',
    this.course = '',
  });
}
