import 'package:flutter/material.dart';

/// Card containing start/end date-time pickers and the activity notes input field.
class ActivityTimeNoteCard extends StatelessWidget {
  final DateTime startDate;
  final TimeOfDay startTime;
  final DateTime endDate;
  final TimeOfDay endTime;
  final TextEditingController notesController;
  final VoidCallback onPickStartDate;
  final VoidCallback onPickStartTime;
  final VoidCallback onPickEndDate;
  final VoidCallback onPickEndTime;

  const ActivityTimeNoteCard({
    super.key,
    required this.startDate,
    required this.startTime,
    required this.endDate,
    required this.endTime,
    required this.notesController,
    required this.onPickStartDate,
    required this.onPickStartTime,
    required this.onPickEndDate,
    required this.onPickEndTime,
  });

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Widget _buildDateTimeRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required DateTime date,
    required TimeOfDay time,
    required VoidCallback onPickDate,
    required VoidCallback onPickTime,
  }) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: Colors.white70, size: 20),
      title: Text(
        label,
        style: const TextStyle(color: Colors.white70, fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: onPickDate,
            child: Text(
              _formatDate(date),
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: onPickTime,
            child: Text(
              time.format(context),
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF263238),
      child: Column(
        children: [
          _buildDateTimeRow(
            context,
            icon: Icons.play_circle_outline,
            label: 'Start',
            date: startDate,
            time: startTime,
            onPickDate: onPickStartDate,
            onPickTime: onPickStartTime,
          ),
          const Divider(height: 1, color: Colors.white12, indent: 50),
          _buildDateTimeRow(
            context,
            icon: Icons.stop_circle_outlined,
            label: 'End',
            date: endDate,
            time: endTime,
            onPickDate: onPickEndDate,
            onPickTime: onPickEndTime,
          ),
          const Divider(height: 1, color: Colors.white12, indent: 50),
          ListTile(
            dense: true,
            leading: const Icon(
              Icons.edit_note_outlined,
              color: Colors.white70,
              size: 20,
            ),
            title: TextField(
              controller: notesController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Write a note...',
                hintStyle: TextStyle(color: Colors.white38),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
