
import 'package:html/dom.dart' as html_dom;
import 'package:html/parser.dart' as html_parser;

class Webinar {
  final String title;
  final String date;
  final String meta;
  final String description;
  final String imageUrl;
  final String imageAlt;
  final String registrationUrl;
  final String registrationText;

  const Webinar({
    required this.title,
    required this.date,
    required this.meta,
    required this.description,
    required this.imageUrl,
    required this.imageAlt,
    required this.registrationUrl,
    required this.registrationText,
  });

  static List<Webinar> fromShopifyHtml(String html) {
    final document = html_parser.parse(html);
    final cards = document.querySelectorAll('.wb-card');

    return cards.map((card) {
      final image = card.querySelector('img');
      final link = card.querySelector('.wb-body a');

      return Webinar(
        title: card.querySelector('h2')?.text.trim() ?? '',
        date: card.querySelector('.wb-date')?.text.trim() ?? '',
        meta: card.querySelector('.wb-meta')?.text.trim() ?? '',
        description: card.querySelector('.wb-desc')?.text.trim() ?? '',
        imageUrl: image?.attributes['src'] ?? '',
        imageAlt: image?.attributes['alt'] ?? '',
        registrationUrl: link?.attributes['href'] ?? '',
        registrationText: link?.text.trim() ?? '',
      );
    }).toList();
  }
}
class WebinarDetails {
  final String title;
  final String heroImageUrl;
  final String heroImageAlt;
  final String eyebrow;
  final String introduction;
  final String schedule;
  final String calendarUrl;

  // Countdown
  final DateTime? eventDateTimeUtc;

  // Registration form
  final String firstNameLabel;
  final String emailLabel;
  final String submitButtonText;
  final String consentText;
  final String formAction;
  final String formMethod;
  final String successTitle;
  final String successMessage;

  // Topics
  final List<WebinarTopic> topics;

  // Promotion
  final String promotionTitle;
  final String promotionDescription;
  final String promotionUrl;
  final String promotionButtonText;

  const WebinarDetails({
    required this.title,
    required this.heroImageUrl,
    required this.heroImageAlt,
    required this.eyebrow,
    required this.introduction,
    required this.schedule,
    required this.calendarUrl,
    required this.eventDateTimeUtc,
    required this.firstNameLabel,
    required this.emailLabel,
    required this.submitButtonText,
    required this.consentText,
    required this.formAction,
    required this.formMethod,
    required this.successTitle,
    required this.successMessage,
    required this.topics,
    required this.promotionTitle,
    required this.promotionDescription,
    required this.promotionUrl,
    required this.promotionButtonText,
  });


  factory WebinarDetails.fromShopifyHtml(String html) {
    final document = html_parser.parse(html);
    final root = document.body ?? document.documentElement!;

    String clean(String? value) {
      return (value ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
    }

    // Hero section
    final image = root.querySelector('.tw-photo img');

    final title = clean(root.querySelector('.tw-title')?.text);
    final heroImageUrl = image?.attributes['src'] ?? '';
    final heroImageAlt = image?.attributes['alt'] ?? '';

    // Introductory content
    final eyebrow = clean(root.querySelector('.tw-kicker')?.text);
    final introduction = clean(root.querySelector('.tw-lede')?.text);
    final schedule = clean(root.querySelector('.tw-when')?.text);

    // Google Calendar
    String calendarUrl = '';

    final calendarLink = root.querySelector(
      '#tw-done a[href*="calendar.google.com"]',
    );

    calendarUrl = calendarLink?.attributes['href'] ?? '';

    // Registration form
    final registrationForm = root.querySelector('#tw-form');

    String firstNameLabel = 'First name';
    String emailLabel = 'Email';
    String submitButtonText = 'Save My Seat';
    String consentText = '';

    String formAction = '';
    String formMethod = 'POST';

    if (registrationForm != null) {
      formAction = registrationForm.attributes['action'] ?? '';

      formMethod = (registrationForm.attributes['method'] ?? 'POST')
          .toUpperCase();

      firstNameLabel = clean(
        registrationForm.querySelector('label[for="tw-fname"]')?.text,
      ).isNotEmpty
          ? clean(
        registrationForm.querySelector('label[for="tw-fname"]')?.text,
      )
          : 'First name';

      emailLabel = clean(
        registrationForm.querySelector('label[for="tw-email"]')?.text,
      ).isNotEmpty
          ? clean(
        registrationForm.querySelector('label[for="tw-email"]')?.text,
      )
          : 'Email';

      submitButtonText = clean(
        registrationForm.querySelector('button[type="submit"]')?.text,
      );

      if (submitButtonText.isEmpty) {
        submitButtonText = 'Save My Seat';
      }

      consentText = clean(
        registrationForm.querySelector('#tw-fine')?.text,
      );
    }

    // Registration success message
    final successSection = root.querySelector('#tw-done');

    final successTitle = clean(
      successSection?.querySelector('h2')?.text,
    );

    final successMessage = clean(
      successSection?.querySelector('p')?.text,
    );

    // Webinar topics
    final topics = <WebinarTopic>[];

    for (final item in root.querySelectorAll('.tw-learn li')) {
      final topicTitle = clean(item.querySelector('h3')?.text);
      final description = clean(item.querySelector('p')?.text);

      if (topicTitle.isNotEmpty) {
        topics.add(
          WebinarTopic(
            title: topicTitle,
            description: description,
          ),
        );
      }
    }

    // Promotion section
    final promotionSection = root.querySelector('.tw-class');

    final promotionTitle = clean(
      promotionSection?.querySelector('h2')?.text,
    );

    final promotionDescription = clean(
      promotionSection?.querySelector('p')?.text,
    );

    final promotionLink = promotionSection?.querySelector('a');

    final promotionUrl = promotionLink?.attributes['href'] ?? '';

    final promotionButtonText = clean(promotionLink?.text);

    return WebinarDetails(
      title: title,
      heroImageUrl: heroImageUrl,
      heroImageAlt: heroImageAlt,
      eyebrow: eyebrow,
      introduction: introduction,
      schedule: schedule,
      calendarUrl: calendarUrl,
      eventDateTimeUtc: _parseEasternDate(schedule),
      firstNameLabel: firstNameLabel,
      emailLabel: emailLabel,
      submitButtonText: submitButtonText,
      consentText: consentText,
      formAction: formAction,
      formMethod: formMethod,
      successTitle: successTitle,
      successMessage: successMessage,
      topics: topics,
      promotionTitle: promotionTitle,
      promotionDescription: promotionDescription,
      promotionUrl: promotionUrl,
      promotionButtonText: promotionButtonText,
    );
  }



  static DateTime? _parseEasternDate(String schedule) {
    final regex = RegExp(
      r'(January|February|March|April|May|June|July|August|September|October|November|December)\s+(\d{1,2}),\s*(\d{4}).*?(\d{1,2}):(\d{2})\s*(am|pm)\s*ET',
      caseSensitive: false,
    );

    final match = regex.firstMatch(schedule);

    if (match == null) return null;

    const months = {
      'january': 1,
      'february': 2,
      'march': 3,
      'april': 4,
      'may': 5,
      'june': 6,
      'july': 7,
      'august': 8,
      'september': 9,
      'october': 10,
      'november': 11,
      'december': 12,
    };

    final month = months[match.group(1)!.toLowerCase()]!;
    final day = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);

    var hour = int.parse(match.group(4)!);
    final minute = int.parse(match.group(5)!);
    final period = match.group(6)!.toLowerCase();

    if (period == 'pm' && hour != 12) hour += 12;
    if (period == 'am' && hour == 12) hour = 0;

    final date = DateTime(year, month, day);

    // US Eastern daylight saving time:
    // Starts on the second Sunday in March.
    // Ends on the first Sunday in November.
    final marchFirst = DateTime(year, 3, 1);
    final secondSundayMarch =
        1 + ((7 - marchFirst.weekday) % 7) + 7;

    final novemberFirst = DateTime(year, 11, 1);
    final firstSundayNovember =
        1 + ((7 - novemberFirst.weekday) % 7);

    final afterMarchStart =
        date.isAfter(DateTime(year, 3, secondSundayMarch)) ||
            (date.month == 3 && date.day == secondSundayMarch);

    final beforeNovemberEnd =
    date.isBefore(DateTime(year, 11, firstSundayNovember));

    final isDaylightTime = afterMarchStart && beforeNovemberEnd;

    final easternOffset = isDaylightTime ? 4 : 5;

    return DateTime.utc(
      year,
      month,
      day,
      hour + easternOffset,
      minute,
    );
  }

}

class WebinarTopic {
  final String title;
  final String description;

  const WebinarTopic({
    required this.title,
    required this.description,
  });
}
