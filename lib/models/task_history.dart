class TaskHistory {
  final String title;
  final String category;
  final int priority;
  final int completed;

  TaskHistory({
    required this.title,
    required this.category,
    required this.priority,
    required this.completed,
  });

  factory TaskHistory.fromMap(Map<String, dynamic> map) {
    return TaskHistory(
      title: map['title'],
      category: map['category'],
      priority: map['priority'],
      completed: map['completed'],
    );
  }
}
