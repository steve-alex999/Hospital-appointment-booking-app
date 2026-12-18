import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/shell.dart';

String _stamp(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}${two(t.month)}${two(t.day)}T${two(t.hour)}${two(t.minute)}00';
}

/// A link that opens Google Calendar with the appointment filled in.
///
/// The original app tried to write straight into the patient's calendar,
/// which needed a Google sign-in it could not complete on a phone. A link
/// needs no sign-in from the app and leaves the choice to the patient.
Uri googleCalendarLink(Booking booking, DateTime start) {
  final department = departmentById(booking.departmentId);
  final end = start.add(const Duration(minutes: 30));
  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': 'Hospital appointment, ${department.name}',
    'dates': '${_stamp(start)}/${_stamp(end)}',
    'details': 'Queue token ${booking.token}. Booked with Leso.',
    'location': department.room,
  });
}

class AddToCalendarButton extends StatelessWidget {
  const AddToCalendarButton({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    return BusyButton(
      label: 'Add to Google Calendar',
      icon: Icons.event_outlined,
      kind: BusyButtonKind.outlined,
      onPressed: () async {
        final store = StoreScope.read(context);
        final link =
            googleCalendarLink(booking, store.queueInfo(booking).estimatedTime);
        var opened = false;
        try {
          opened =
              await launchUrl(link, mode: LaunchMode.externalApplication);
        } catch (_) {
          opened = false;
        }
        if (!opened && context.mounted) {
          showToast(context, 'Google Calendar could not be opened on this device.');
        }
      },
    );
  }
}
