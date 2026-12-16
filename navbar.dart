import 'package:flutter/material.dart';
import 'cities_data.dart';
import 'location_picker.dart';
import 'italy_holidays_data.dart';

String _englishDateLabel(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];
  return '${months[date.month - 1]}-${date.day}';
}

// ==========================================================
// ছুটির দিন — italy_holidays_data.dart থেকে (calendar_section-এর
// মতোই একই পদ্ধতিতে)। তালিকার তারিখ বাংলা সংখ্যার, তাই ইংরেজি
// সংখ্যায় বদলে পড়া হয়। কী: 'বছর-মাস-দিন'।
// ==========================================================
const Map<String, String> _bnToEnDigit = {
  '০': '0',
  '১': '1',
  '২': '2',
  '৩': '3',
  '৪': '4',
  '৫': '5',
  '৬': '6',
  '৭': '7',
  '৮': '8',
  '৯': '9',
};

const List<String> _banglaMonths = [
  'জানুয়ারি',
  'ফেব্রুয়ারি',
  'মার্চ',
  'এপ্রিল',
  'মে',
  'জুন',
  'জুলাই',
  'আগস্ট',
  'সেপ্টেম্বর',
  'অক্টোবর',
  'নভেম্বর',
  'ডিসেম্বর'
];

const List<String> _banglaMonthsEn = _banglaMonths;

const List<String> _weekdayShort = [
  'সোম',
  'মঙ্গল',
  'বুধ',
  'বৃহ',
  'শুক্র',
  'শনি',
  'রবি'
];

Map<String, String> _italyHolidayMap(int year) {
  final result = <String, String>{};
  final list = italyHolidaysByYear[year];
  if (list == null) return result;

  for (final h in list) {
    var ascii = h.gregorianLabel;
    _bnToEnDigit.forEach((bn, en) {
      ascii = ascii.replaceAll(bn, en);
    });
    final match = RegExp(r'^(\d+)\s+(\S+)\s+(\d{4})').firstMatch(ascii);
    if (match == null) continue;
    final day = int.parse(match.group(1)!);
    final monthIndex = _banglaMonthsEn.indexOf(match.group(2)!);
    final y = int.parse(match.group(3)!);
    if (monthIndex < 0) continue;
    result['$y-${monthIndex + 1}-$day'] = h.titleBangla;
  }
  return result;
}

// বাছাই করা শহর ইতালিতে কিনা — country ফিল্ড অথবা স্থানাঙ্ক দেখে।
bool _isInItaly(CityLocation city) {
  if (city.country.toLowerCase().contains('ital')) return true;
  return city.lat >= 36.0 &&
      city.lat <= 47.5 &&
      city.lng >= 6.0 &&
      city.lng <= 19.0;
}

class NavbarHeader extends StatefulWidget implements PreferredSizeWidget {
  final CityLocation selectedCity;
  final void Function(CityLocation city) setSelectedCity;
  final void Function(String tab) setActiveTab;

  const NavbarHeader({
    super.key,
    required this.selectedCity,
    required this.setSelectedCity,
    required this.setActiveTab,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  State<NavbarHeader> createState() => _NavbarHeaderState();
}

class _NavbarHeaderState extends State<NavbarHeader> {
  DateTime selectedDate = DateTime.now();

  Future<void> _openDatePicker(BuildContext context) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _MarkedDatePickerDialog(
        initialDate: selectedDate,
        showHolidays: _isInItaly(widget.selectedCity),
      ),
    );

    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      // elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 12,
      title: Row(
        children: [
          // Profile
          InkWell(
            onTap: () => widget.setActiveTab('profile'),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? Colors.green[900] : Colors.green[50],
                border: Border.all(
                  color: Colors.green.withOpacity(0.4),
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.person,
                color: isDark ? Colors.green[200] : Colors.green[800],
                size: 20,
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Date
          Expanded(
            child: InkWell(
              onTap: () => _openDatePicker(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Colors.green[700],
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        _englishDateLabel(selectedDate),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Location
          Expanded(
            child: InkWell(
              onTap: () {
                showLocationPicker(
                  context: context,
                  onCitySelected: (city) {
                    widget.setSelectedCity(city);
                  },
                  onGpsLocation: (lat, lng) {
                    final cities = [
                      ...bangladeshCities,
                      ...worldCities,
                    ];

                    CityLocation? nearest;
                    double minDistance = double.infinity;

                    for (final city in cities) {
                      final distance =
                          (city.lat - lat).abs() + (city.lng - lng).abs();

                      if (distance < minDistance) {
                        minDistance = distance;
                        nearest = city;
                      }
                    }

                    if (nearest != null) {
                      widget.setSelectedCity(nearest);
                    }
                  },
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F172A) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 17,
                      color: Colors.green[700],
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        widget.selectedCity.nameEnglish,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 16,
                      color: Colors.grey[500],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Notification
          InkWell(
            onTap: () => widget.setActiveTab('notification'),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                border: Border.all(
                  color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.notifications_outlined,
                    size: 18,
                    color: Colors.green[700],
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// তারিখ বাছাইয়ের ডায়ালগ — শুক্রবার অ্যাম্বার, ছুটির দিন লাল
// (ইতালিতে থাকলে), আজ সবুজ। দিনে ট্যাপ করলেই বাছাই হয়ে বন্ধ হয়।
// ==========================================================
class _MarkedDatePickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final bool showHolidays;

  const _MarkedDatePickerDialog({
    required this.initialDate,
    required this.showHolidays,
  });

  @override
  State<_MarkedDatePickerDialog> createState() =>
      _MarkedDatePickerDialogState();
}

class _MarkedDatePickerDialogState extends State<_MarkedDatePickerDialog> {
  static const int _minYear = 2000;
  static const int _maxYear = 2050;

  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    _year = widget.initialDate.year;
    _month = widget.initialDate.month;
  }

  void _changeMonth(int delta) {
    final d = DateTime(_year, _month + delta, 1);
    if (d.year < _minYear || d.year > _maxYear) return;
    setState(() {
      _year = d.year;
      _month = d.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final offset = DateTime(_year, _month, 1).weekday - 1; // সোমবার = ০
    final holidays = widget.showHolidays
        ? _italyHolidayMap(_year)
        : const <String, String>{};
    final now = DateTime.now();

    final cells = <Widget>[
      for (var i = 0; i < offset; i++) const SizedBox.shrink(),
      for (var day = 1; day <= daysInMonth; day++)
        _dayCell(DateTime(_year, _month, day), now, holidays, isDark),
    ];

    return Dialog(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => _changeMonth(-1),
                  icon: Icon(Icons.chevron_left,
                      color: isDark ? Colors.white : Colors.black87),
                ),
                Expanded(
                  child: Text(
                    '${_banglaMonths[_month - 1]} $_year',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _changeMonth(1),
                  icon: Icon(Icons.chevron_right,
                      color: isDark ? Colors.white : Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: List.generate(7, (i) {
                final isFriday = i == 4;
                return Expanded(
                  child: Center(
                    child: Text(
                      _weekdayShort[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isFriday
                            ? Colors.amber[isDark ? 400 : 900]
                            : (isDark ? Colors.grey[400] : Colors.grey[700]),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 6),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1.0,
              children: cells,
            ),
            const SizedBox(height: 10),
            _legend(isDark),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(
                    DateTime(now.year, now.month, now.day),
                  ),
                  child: const Text('আজ'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('বাতিল'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayCell(
    DateTime date,
    DateTime now,
    Map<String, String> holidays,
    bool isDark,
  ) {
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final isSelected = date.year == widget.initialDate.year &&
        date.month == widget.initialDate.month &&
        date.day == widget.initialDate.day;
    final isFriday = date.weekday == DateTime.friday;
    final isHoliday =
        holidays.containsKey('${date.year}-${date.month}-${date.day}');

    Color bg = Colors.transparent;
    Color textColor = isDark ? Colors.white : Colors.black87;

    if (isHoliday) {
      bg = isDark ? Colors.red[900]!.withOpacity(0.5) : Colors.red[50]!;
      textColor = isDark ? Colors.red[200]! : Colors.red[800]!;
    } else if (isFriday) {
      bg = isDark ? Colors.amber[900]!.withOpacity(0.35) : Colors.amber[50]!;
      textColor = isDark ? Colors.amber[300]! : Colors.amber[900]!;
    }

    if (isToday) {
      bg = Colors.green[700]!;
      textColor = Colors.white;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => Navigator.of(context).pop(date),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: isSelected
              ? Border.all(color: Colors.green[isDark ? 400 : 900]!, width: 2)
              : null,
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _legend(bool isDark) {
    Widget item(Color color, String label) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isDark ? Colors.grey[400] : Colors.grey[700],
            ),
          ),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        item(Colors.green[700]!, 'আজ'),
        item(Colors.amber[400]!, 'জুমা'),
        if (widget.showHolidays) item(Colors.red[300]!, 'ছুটি'),
      ],
    );
  }
}

class PrimaryBottomNav extends StatelessWidget {
  final String activeTab;
  final void Function(String tab) setActiveTab;

  const PrimaryBottomNav({
    super.key,
    required this.activeTab,
    required this.setActiveTab,
  });

  static const List<Map<String, dynamic>> _tabs = [
    {'id': 'ilm', 'label': 'ইলম', 'icon': Icons.menu_book},
    {'id': 'amal', 'label': 'আমল', 'icon': Icons.check_box_outlined},
    {'id': 'seba', 'label': 'সেবা', 'icon': Icons.shopping_bag_outlined},
    {'id': 'bibidh', 'label': 'বিবিধ', 'icon': Icons.grid_view},
  ];

  bool _isTabActive(String id) {
    if (activeTab == id) return true;

    if (id == 'ilm') {
      return ['home', 'quran', 'hadith'].contains(activeTab);
    }

    if (id == 'amal') {
      return ['prayer', 'dua', 'tasbih'].contains(activeTab);
    }

    if (id == 'bibidh') {
      return ['qibla', 'calendar', 'settings', 'profile'].contains(activeTab);
    }

    if (id == 'seba') {
      return ['seba', 'alarm'].contains(activeTab);
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: _tabs.map((tab) {
          final id = tab['id'] as String;
          final active = _isTabActive(id);

          return InkWell(
            onTap: () => setActiveTab(id),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: active
                    ? (isDark ? Colors.green[950] : Colors.green[50])
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    tab['icon'] as IconData,
                    size: 20,
                    color: active ? Colors.green[700] : Colors.grey,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tab['label'] as String,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                      color: active ? Colors.green[800] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
