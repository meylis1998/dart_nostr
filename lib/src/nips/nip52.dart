import '../core/event.dart';
import '../core/event_kind.dart';

/// NIP-52: Calendar Events.
///
/// Addressable events for date-based (kind 31922) and time-based (kind 31923)
/// calendar events, plus calendars (kind 31924) and RSVPs (kind 31925).
class Nip52 {
  const Nip52._();

  /// Create a date-based calendar event.
  static Event createDateEvent({
    required String privateKey,
    required String identifier,
    required String title,
    required String startDate,
    String? endDate,
    String? location,
    String? description,
    List<String> hashtags = const [],
    List<String> participantPubkeys = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      ['start', startDate],
      if (endDate != null) ['end', endDate],
      if (location != null) ['location', location],
      for (final tag in hashtags) ['t', tag],
      for (final pk in participantPubkeys) ['p', pk],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.dateCalendarEvent,
      content: description ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a time-based calendar event.
  static Event createTimeEvent({
    required String privateKey,
    required String identifier,
    required String title,
    required int startTimestamp,
    int? endTimestamp,
    String? startTzid,
    String? endTzid,
    String? location,
    String? description,
    List<String> hashtags = const [],
    List<String> participantPubkeys = const [],
    List<List<String>> additionalTags = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      ['start', startTimestamp.toString()],
      if (endTimestamp != null) ['end', endTimestamp.toString()],
      if (startTzid != null) ['start_tzid', startTzid],
      if (endTzid != null) ['end_tzid', endTzid],
      if (location != null) ['location', location],
      for (final tag in hashtags) ['t', tag],
      for (final pk in participantPubkeys) ['p', pk],
      ...additionalTags,
    ];

    return Event.sign(
      kind: EventKind.timeCalendarEvent,
      content: description ?? '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create a calendar (collection of calendar events).
  static Event createCalendar({
    required String privateKey,
    required String identifier,
    required String title,
    List<String> eventCoordinates = const [],
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['title', title],
      for (final coord in eventCoordinates) ['a', coord],
    ];

    return Event.sign(
      kind: EventKind.calendar,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Create an RSVP for a calendar event.
  static Event createRsvp({
    required String privateKey,
    required String identifier,
    required String calendarEventCoordinate,
    required RsvpStatus status,
    String? freebusy,
  }) {
    final tags = <List<String>>[
      ['d', identifier],
      ['a', calendarEventCoordinate],
      ['status', status.name],
      if (freebusy != null) ['fb', freebusy],
    ];

    return Event.sign(
      kind: EventKind.calendarRsvp,
      content: '',
      tags: tags,
      privateKey: privateKey,
    );
  }

  /// Parse calendar event metadata.
  static CalendarEventData parseCalendarEvent(Event event) {
    return CalendarEventData(
      identifier: event.dTag ?? '',
      title: event.getFirstTagValue('title') ?? '',
      start: event.getFirstTagValue('start'),
      end: event.getFirstTagValue('end'),
      location: event.getFirstTagValue('location'),
      description: event.content,
    );
  }
}

/// Calendar event data.
class CalendarEventData {
  final String identifier;
  final String title;
  final String? start;
  final String? end;
  final String? location;
  final String description;

  const CalendarEventData({
    required this.identifier,
    required this.title,
    this.start,
    this.end,
    this.location,
    required this.description,
  });
}

/// RSVP status values.
enum RsvpStatus { accepted, declined, tentative }
