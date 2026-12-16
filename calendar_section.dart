import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'prayer_times.dart';
import 'nafl_times.dart';
import 'cities_data.dart';
import 'islamic_dates.dart';
import 'italy_holidays_data.dart';

// ==========================================================
// ক্যালেন্ডার — মাসের গ্রিড (ইংরেজি তারিখের নিচে হিজরি তারিখ), রঙিন
// চিহ্নসহ। কোনো দিনে ট্যাপ করলে নিচে সেই দিনের নামাজ, নিষিদ্ধ সময়
// ও নফলের সময় দেখায়।
// ==========================================================
class CalendarSection extends StatefulWidget {
  final CityLocation selectedCity;

  const CalendarSection({super.key, required this.selectedCity});

  @override
  State<CalendarSection> createState() => _CalendarSectionState();
}

class _CalendarSectionState extends State<CalendarSection> {
  late int selectedMonth;
  late int selectedYear;
  late DateTime selectedDate;

  // ব্যবহারকারীর বাছাই করা সময় হিসাবের পদ্ধতি (হোম/নামাজ পেজের মতোই)।
  String _calcMethod = 'IslamicFoundation';

  static const List<String> _banglaMonths = [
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

  static const List<String> _banglaWeekdays = [
    'সোমবার',
    'মঙ্গলবার',
    'বুধবার',
    'বৃহস্পতিবার',
    'শুক্রবার',
    'শনিবার',
    'রবিবার'
  ];

  // সপ্তাহের শুরু সোমবার। শনিবার থেকে শুরু চাইলে বলো।
  static const List<String> _weekdayShort = [
    'সোম',
    'মঙ্গল',
    'বুধ',
    'বৃহ',
    'শুক্র',
    'শনি',
    'রবি'
  ];

  static const Map<String, String> _bnToEnDigit = {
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

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    selectedMonth = now.month;
    selectedYear = now.year;
    selectedDate = DateTime(now.year, now.month, now.day);
    _loadCalcMethod();
  }

  Future<void> _loadCalcMethod() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('nur_calc_method');
    if (saved != null && saved != _calcMethod && mounted) {
      setState(() => _calcMethod = saved);
    }
  }

  int get _daysInMonth => DateTime(selectedYear, selectedMonth + 1, 0).day;

  // বাছাই করা শহর ইতালিতে কিনা — country ফিল্ড অথবা স্থানাঙ্ক দেখে।
  bool get _isInItaly {
    final city = widget.selectedCity;
    if (city.country.toLowerCase().contains('ital')) return true;
    return city.lat >= 36.0 &&
        city.lat <= 47.5 &&
        city.lng >= 6.0 &&
        city.lng <= 19.0;
  }

  DateTime _defaultSelectedFor(int year, int month) {
    final now = DateTime.now();
    if (now.year == year && now.month == month) {
      return DateTime(now.year, now.month, now.day);
    }
    return DateTime(year, month, 1);
  }

  void _changeMonth(int delta) {
    final d = DateTime(selectedYear, selectedMonth + delta, 1);
    setState(() {
      selectedYear = d.year;
      selectedMonth = d.month;
      selectedDate = _defaultSelectedFor(d.year, d.month);
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      selectedYear = now.year;
      selectedMonth = now.month;
      selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  // ইসলামিক গুরুত্বপূর্ণ দিন — হিজরি তারিখ থেকে (গণনাভিত্তিক)।
  String? _islamicEventName(HijriCalendar h) {
    final m = h.hMonth;
    final d = h.hDay;
    if (m == 1 && d == 1) return 'ইসলামি নববর্ষ';
    if (m == 1 && d == 10) return 'আশুরা';
    if (m == 9 && d == 1) return 'রমযানের শুরু';
    if (m == 10 && d == 1) return 'ঈদুল ফিতর';
    if (m == 12 && d == 9) return 'আরাফার দিন';
    if (m == 12 && d == 10) return 'ঈদুল আযহা';
    return null;
  }

  // ইতালির সরকারি ছুটির তালিকা থেকে 'বছর-মাস-দিন' → নাম। তালিকার
  // তারিখ বাংলা সংখ্যার লেখা, তাই ইংরেজি সংখ্যায় বদলে পড়া হয়।
  Map<String, String> _italyHolidayMap() {
    final result = <String, String>{};
    if (!_isInItaly) return result;

    final list = italyHolidaysByYear[selectedYear];
    if (list == null) return result;

    for (final h in list) {
      var ascii = h.gregorianLabel;
      _bnToEnDigit.forEach((bn, en) {
        ascii = ascii.replaceAll(bn, en);
      });
      final match = RegExp(r'^(\d+)\s+(\S+)\s+(\d{4})').firstMatch(ascii);
      if (match == null) continue;
      final day = int.parse(match.group(1)!);
      final monthIndex = _banglaMonths.indexOf(match.group(2)!);
      final year = int.parse(match.group(3)!);
      if (monthIndex < 0) continue;
      result['$year-${monthIndex + 1}-$day'] = h.titleBangla;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final italyHolidays = _italyHolidayMap();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        const SizedBox(height: 12),
        _buildWeekdayRow(),
        const SizedBox(height: 6),
        _buildGrid(italyHolidays),
        const SizedBox(height: 10),
        _buildLegend(),
        const SizedBox(height: 14),
        _buildSelectedTags(italyHolidays),
        _buildDayCard(selectedDate),
        const SizedBox(height: 16),
        _buildImportantDaysCard(),
        if (_isInItaly) ...[
          const SizedBox(height: 12),
          _buildItalyHolidaysCard(),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  // ---------------- হেডার (মাস বদলানো) ----------------
  Widget _buildHeader() {
    final first = DateTime(selectedYear, selectedMonth, 1);
    final last = DateTime(selectedYear, selectedMonth, _daysInMonth);
    final hFirst = HijriCalendar.fromDate(first);
    final hLast = HijriCalendar.fromDate(last);
    final hijriSpan = hFirst.hMonth == hLast.hMonth
        ? '${hFirst.longMonthName} ${hFirst.hYear} হি.'
        : '${hFirst.longMonthName} - ${hLast.longMonthName} ${hLast.hYear} হি.';

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF0F2E2A)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_left, color: Colors.white),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${_banglaMonths[selectedMonth - 1]} $selectedYear',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '🌙 $hijriSpan',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '📍 ${widget.selectedCity.nameEnglish}',
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _goToToday,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'আজ',
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- সপ্তাহের দিনের নাম ----------------
  Widget _buildWeekdayRow() {
    return Row(
      children: List.generate(7, (i) {
        final isFriday = i == 4;
        return Expanded(
          child: Center(
            child: Text(
              _weekdayShort[i],
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isFriday ? Colors.amber[900] : Colors.grey[700],
              ),
            ),
          ),
        );
      }),
    );
  }

  // ---------------- মাসের গ্রিড ----------------
  Widget _buildGrid(Map<String, String> italyHolidays) {
    final first = DateTime(selectedYear, selectedMonth, 1);
    final offset = first.weekday - 1; // সোমবার = ০

    final cells = <Widget>[
      for (var i = 0; i < offset; i++) const SizedBox.shrink(),
      for (var day = 1; day <= _daysInMonth; day++)
        _buildDayCell(
          DateTime(selectedYear, selectedMonth, day),
          italyHolidays,
        ),
    ];

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      childAspectRatio: 0.8,
      children: cells,
    );
  }

  Widget _buildDayCell(DateTime date, Map<String, String> italyHolidays) {
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final isSelected = date.year == selectedDate.year &&
        date.month == selectedDate.month &&
        date.day == selectedDate.day;
    final isFriday = date.weekday == DateTime.friday;

    final hijri = HijriCalendar.fromDate(date);
    final event = _islamicEventName(hijri);
    final holiday = italyHolidays['${date.year}-${date.month}-${date.day}'];

    Color bg = Colors.white;
    Color numColor = Colors.black87;
    Color hijriColor = Colors.green[700]!;
    Color borderColor = Colors.grey[300]!;

    if (holiday != null) {
      bg = Colors.red[50]!;
      numColor = Colors.red[800]!;
      borderColor = Colors.red[200]!;
    } else if (isFriday) {
      bg = Colors.amber[50]!;
      numColor = Colors.amber[900]!;
      borderColor = Colors.amber[200]!;
    }

    if (event != null && holiday == null) {
      bg = Colors.purple[50]!;
      numColor = Colors.purple[800]!;
      borderColor = Colors.purple[200]!;
    }

    if (isToday) {
      bg = Colors.green[700]!;
      numColor = Colors.white;
      hijriColor = Colors.white70;
      borderColor = Colors.green[700]!;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => selectedDate = date),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? Colors.green[900]! : borderColor,
            width: isSelected ? 2.2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                color: numColor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              '${hijri.hDay}',
              style: TextStyle(color: hijriColor, fontSize: 9),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 5,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (event != null) _dot(Colors.purple[400]!, isToday),
                  if (holiday != null) _dot(Colors.red[400]!, isToday),
                  if (isFriday && event == null && holiday == null)
                    _dot(Colors.amber[700]!, isToday),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color color, bool onDark) {
    return Container(
      width: 5,
      height: 5,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(
        color: onDark ? Colors.white : color,
        shape: BoxShape.circle,
      ),
    );
  }

  // ---------------- রঙের ব্যাখ্যা ----------------
  Widget _buildLegend() {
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
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[700])),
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
        item(Colors.purple[300]!, 'ইসলামিক দিবস'),
        if (_isInItaly) item(Colors.red[300]!, 'ইতালির ছুটি'),
      ],
    );
  }

  // ---------------- বাছাই করা দিনের নাম/ট্যাগ ----------------
  Widget _buildSelectedTags(Map<String, String> italyHolidays) {
    final date = selectedDate;
    final hijri = HijriCalendar.fromDate(date);
    final event = _islamicEventName(hijri);
    final holiday = italyHolidays['${date.year}-${date.month}-${date.day}'];

    final tags = <Widget>[];

    Widget chip(String text, Color color) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    if (date.weekday == DateTime.friday) {
      tags.add(chip('🕌 জুমার দিন', Colors.amber[900]!));
    }
    if (event != null) {
      tags.add(chip('🌙 $event', Colors.purple[700]!));
    }
    if (holiday != null) {
      tags.add(chip('🇮🇹 $holiday', Colors.red[700]!));
    }

    if (tags.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: tags,
      ),
    );
  }

  // ---------------- বাছাই করা দিনের বিস্তারিত ----------------
  Widget _buildDayCard(DateTime date) {
    final prayerTimes = calculatePrayerTimes(
      widget.selectedCity.lat,
      widget.selectedCity.lng,
      method: _calcMethod,
      date: date,
    );
    final nafl = calculateNaflTimes(prayerTimes);
    // নিষিদ্ধ সময়ের সঠিক রেঞ্জ — হোম ও নামাজ পেজের মতোই একই হিসাব থেকে।
    final forbiddenTimes = calculateForbiddenTimes(prayerTimes);

    final hijri = HijriCalendar.fromDate(date);
    final hijriStr = '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} হি.';
    final weekdayName = _banglaWeekdays[date.weekday - 1];

    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isToday ? const Color(0xFFE6F2EC) : const Color(0xFFEFF3F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isToday ? Colors.green : Colors.grey[300]!,
          width: isToday ? 1.8 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$weekdayName ${date.day} ${_banglaMonths[date.month - 1]}, ${date.year}',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.green[800],
                fontWeight: FontWeight.bold,
                fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            '🌙 $hijriStr',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.green[700], fontSize: 11),
          ),
          const SizedBox(height: 12),

          // ---- ফরজ নামাজ টেবিল (২ কলাম) ----
          _buildTwoColRow('ফজর', '${prayerTimes.fajr} - ${prayerTimes.sunrise}',
              'যুহর', '${prayerTimes.dhuhr} - ${prayerTimes.asrHanafi}'),
          const Divider(height: 18),
          _buildTwoColRow(
              'আসর (হানাফি)',
              '${prayerTimes.asrHanafi} - ${prayerTimes.maghrib}',
              'আসর (শাফেয়ী)',
              '${prayerTimes.asr} - ${prayerTimes.maghrib}'),
          const Divider(height: 18),
          _buildTwoColRow(
              'মাগরিব',
              '${prayerTimes.maghrib} - ${prayerTimes.isha}',
              'ইশা',
              '${prayerTimes.isha} - ${prayerTimes.fajr}'),

          const SizedBox(height: 14),
          Text('নামাযের নিষিদ্ধ সময়',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.red[700],
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: forbiddenTimes
                .map(
                  (ft) => Expanded(
                    child: _smallLabelValue(
                      ft.label,
                      '${ft.start} - ${ft.end}',
                    ),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 14),
          Text('নফল নামায',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.green[800],
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
          const SizedBox(height: 8),
          _buildThreeColRow(
            'তাহাজ্জুদ শেষ',
            prayerTimes.fajr,
            'ইশরাক',
            '${nafl.ishraqStart} - ${nafl.ishraqEnd}',
            'চাশত',
            '${nafl.chashtStart} - ${nafl.chashtEnd}',
          ),
        ],
      ),
    );
  }

  Widget _buildTwoColRow(
      String label1, String value1, String label2, String value2) {
    return Row(
      children: [
        Expanded(child: _labelValueCol(label1, value1)),
        Container(width: 1, height: 34, color: Colors.grey[300]),
        Expanded(child: _labelValueCol(label2, value2)),
      ],
    );
  }

  Widget _labelValueCol(String label, String value) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Colors.black87)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
      ],
    );
  }

  Widget _buildThreeColRow(
    String l1,
    String v1,
    String l2,
    String v2,
    String l3,
    String v3,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _smallLabelValue(l1, v1)),
        Expanded(child: _smallLabelValue(l2, v2)),
        Expanded(child: _smallLabelValue(l3, v3)),
      ],
    );
  }

  Widget _smallLabelValue(String label, String value) {
    return Column(
      children: [
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.black87)),
        const SizedBox(height: 2),
        Text(value,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: Colors.grey[700])),
      ],
    );
  }

  // ---------------- ইসলামিক গুরুত্বপূর্ণ দিনের তালিকা ----------------
  Widget _buildImportantDaysCard() {
    final events = selectedYear == 2026
        ? islamicEvents2026
        : selectedYear == 2027
            ? islamicEvents2027
            : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF3F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('গুরুত্বপূর্ণ দিনসমূহ — $selectedYear',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.green[800],
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
          const SizedBox(height: 4),
          const Text(
            '⚠️ চাঁদ দেখার উপর নির্ভরশীল, তাই তারিখ আনুমানিক/সম্ভাব্য',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.orange, fontSize: 9),
          ),
          const SizedBox(height: 10),
          if (events == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '$selectedYear সালের গুরুত্বপূর্ণ দিনের তালিকা এখনো যোগ করা হয়নি।',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            )
          else
            ...events.map(
              (event) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(event.nameBangla,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(event.hijriDate,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey[600])),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(event.gregorianDate,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.green[700])),
                        ),
                      ],
                    ),
                    const Divider(height: 14),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------- ইতালির সরকারি ছুটির তালিকা ----------------
  Widget _buildItalyHolidaysCard() {
    final holidays = italyHolidaysByYear[selectedYear];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF3F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('🇮🇹 ইতালির সরকারি ছুটি — $selectedYear',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.green[800],
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
          const SizedBox(height: 10),
          if (holidays == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '$selectedYear সালের ছুটির তালিকা এখনো যোগ করা হয়নি।',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            )
          else
            ...holidays.map(
              (h) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(h.titleBangla,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12)),
                              const SizedBox(height: 2),
                              Text(h.titleItalian,
                                  style: TextStyle(
                                      fontSize: 10, color: Colors.grey[600])),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(h.gregorianLabel,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.green[700])),
                        ),
                      ],
                    ),
                    const Divider(height: 14),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
