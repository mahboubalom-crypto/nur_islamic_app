import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OthersSettingsSection extends StatelessWidget {
  final void Function(String tab)? setActiveTab;

  const OthersSettingsSection({super.key, this.setActiveTab});

  static const String appName = 'Nur Islamic App';
  static const String appVersion = '১.০.০';

  static const List<Map<String, dynamic>> _menuItems = [
    {
      'title': 'থিম (ডার্ক/লাইট)',
      'icon': Icons.dark_mode,
      'color': Color(0xFF546E7A),
      'action': 'theme',
    },
    {
      'title': 'নোটিফিকেশন সেটিংস',
      'icon': Icons.notifications_active,
      'color': Color(0xFF2E7D32),
      'action': 'notification',
    },
    {
      'title': 'আজান শিডিউল ডিবাগ লগ',
      'icon': Icons.bug_report,
      'color': Color(0xFFB8860B),
      'action': 'azan_debug',
    },
    {
      'title': 'আমাদের সম্পর্কে',
      'icon': Icons.info_outline,
      'color': Color(0xFF1565C0),
      'action': 'about',
    },
    {
      'title': 'প্রাইভেসি পলিসি',
      'icon': Icons.privacy_tip_outlined,
      'color': Color(0xFF6A1B9A),
      'action': 'privacy',
    },
    {
      'title': 'শর্তাবলী (Terms & Conditions)',
      'icon': Icons.description_outlined,
      'color': Color(0xFF00897B),
      'action': 'terms',
    },
    {
      'title': 'লাইসেন্স তথ্য',
      'icon': Icons.article_outlined,
      'color': Color(0xFF37474F),
      'action': 'license',
    },
    {
      'title': 'অ্যাপ শেয়ার করুন',
      'icon': Icons.share,
      'color': Color(0xFFF9A825),
      'action': 'share',
    },
    {
      'title': 'রেটিং দিন',
      'icon': Icons.star_rate,
      'color': Color(0xFFF9A825),
      'action': 'rate',
    },
    {
      'title': 'যোগাযোগ করুন',
      'icon': Icons.mail_outline,
      'color': Color(0xFF00897B),
      'action': 'contact',
    },
  ];

  void _handleTap(BuildContext context, String action) {
    switch (action) {
      case 'theme':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ThemeSettingsScreen()),
        );
        return;
      case 'azan_debug':
        if (setActiveTab != null) setActiveTab!('azan_debug');
        return;
      case 'license':
        showLicensePage(
          context: context,
          applicationName: appName,
          applicationVersion: appVersion,
          applicationIcon: const Padding(
            padding: EdgeInsets.all(8),
            child: Icon(Icons.mosque, size: 40, color: Color(0xFF236B34)),
          ),
        );
        return;
      case 'about':
        showAboutDialog(
          context: context,
          applicationName: appName,
          applicationVersion: appVersion,
          applicationIcon:
              const Icon(Icons.mosque, size: 40, color: Color(0xFF236B34)),
          children: const [
            SizedBox(height: 12),
            Text(
              'এই অ্যাপটি বাংলাভাষী মুসলিম উম্মাহর দৈনন্দিন ইবাদত '
              '(নামাজের সময়, কিবলা, তাসবিহ, দোয়া, কুরআন, হাদিস ইত্যাদি) '
              'সহজ করার লক্ষ্যে তৈরি করা হয়েছে।',
              style: TextStyle(fontSize: 13, height: 1.5),
            ),
          ],
        );
        return;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('শীঘ্রই যুক্ত করা হবে'),
            duration: Duration(seconds: 1),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 4),
      children: [
        _buildHeader(context, isDark),
        const SizedBox(height: 16),
        _buildAppCard(isDark),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE1E6E4),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: _menuItems
                .map((item) => _buildMenuRow(context, item, isDark))
                .toList(),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            '© ২০২৬ $appName — সর্বস্বত্ব সংরক্ষিত',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.white38 : Colors.grey[500],
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark) {
    return Row(
      children: [
        if (setActiveTab != null)
          IconButton(
            icon: Icon(Icons.arrow_back,
                color: isDark ? Colors.white : const Color(0xFF1F2937)),
            onPressed: () => setActiveTab!('bibidh'),
          )
        else
          const SizedBox(width: 8),
        Expanded(
          child: Text(
            'সেটিংস ও অন্যান্য',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1F2937),
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }

  Widget _buildAppCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1F4B3F), Color(0xFF2E7D32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F4B3F).withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.mosque, color: Color(0xFF236B34), size: 30),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appName,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'সংস্করণ $appVersion',
                  style: TextStyle(
                    color: Color(0xFFC8E6C9),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuRow(
      BuildContext context, Map<String, dynamic> item, bool isDark) {
    final Color iconColor = item['color'] as Color;

    return InkWell(
      onTap: () => _handleTap(context, item['action'] as String),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF2F1),
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(item['icon'] as IconData, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                item['title'] as String,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF1F2937),
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }
}

// mode: auto | system | light | dark
final ValueNotifier<String> themeMode = ValueNotifier('light');

// (id, নাম, ওপরের বারের রঙ, পাতার রঙ)
const lightPalettes = [
  ('classic', 'ক্লাসিক', Color(0xFF3F6355), Color(0xFFEEF2F1)),
  ('mint', 'মিন্ট', Color(0xFF579457), Color(0xFFF4F8F4)),
  ('sand', 'স্যান্ড', Color(0xFFBDB9AF), Color(0xFFE8E5DA)),
];
const darkPalettes = [
  ('midnight', 'মিডনাইট', Color(0xFF020617), Color(0xFF020617)),
  ('maroon', 'মেরুন', Color(0xFF2E0A18), Color(0xFF420D22)),
  ('teal', 'ডিপ টিল', Color(0xFF073B3B), Color(0xFF0B5252)),
  ('emerald', 'এমারেল্ড', Color(0xFF12482A), Color(0xFF1E6A3C)),
];
final ValueNotifier<String> lightPalette = ValueNotifier('classic');
final ValueNotifier<String> darkPalette = ValueNotifier('midnight');

Future<void> setPalette(bool dark, String id) async {
  (dark ? darkPalette : lightPalette).value = id;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(dark ? 'nur_dark_palette' : 'nur_light_palette', id);
}

Future<void> setThemeMode(String mode) async {
  themeMode.value = mode;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('nur_theme', mode);
}

/// পুরো অ্যাপে থিম বসায়
class ThemeHost extends StatefulWidget {
  final Widget child;
  const ThemeHost({super.key, required this.child});

  @override
  State<ThemeHost> createState() => _ThemeHostState();
}

class _ThemeHostState extends State<ThemeHost> {
  // সেভ করা শহর না থাকলে মিলান
  double _lat = 45.4642;
  double _lng = 9.19;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    themeMode.addListener(_refresh);
    lightPalette.addListener(_refresh);
    darkPalette.addListener(_refresh);
    _load();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    themeMode.removeListener(_refresh);
    lightPalette.removeListener(_refresh);
    darkPalette.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final city = prefs.getString('nur_city');
    if (city != null) {
      final json = jsonDecode(city);
      _lat = (json['lat'] as num).toDouble();
      _lng = (json['lng'] as num).toDouble();
    }
    themeMode.value = prefs.getString('nur_theme') ?? 'light';
    lightPalette.value = prefs.getString('nur_light_palette') ?? 'classic';
    darkPalette.value = prefs.getString('nur_dark_palette') ?? 'midnight';
    _refresh();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  // সূর্য দিগন্তের নিচে কিনা (আনুমানিক হিসাব)
  bool _isNight() {
    final now = DateTime.now().toUtc();
    final day = now.difference(DateTime.utc(now.year)).inDays + 1;
    const rad = math.pi / 180;
    final decl = -23.44 * rad * math.cos(2 * math.pi * (day + 10) / 365);
    final hours = now.hour + now.minute / 60;
    final hourAngle = (15 * (hours - 12) + _lng) * rad;
    final sinAlt = math.sin(_lat * rad) * math.sin(decl) +
        math.cos(_lat * rad) * math.cos(decl) * math.cos(hourAngle);
    return sinAlt < math.sin(-0.833 * rad);
  }

  @override
  Widget build(BuildContext context) {
    final dark = switch (themeMode.value) {
      'dark' => true,
      'auto' => _isNight(),
      'system' => MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      _ => false,
    };

    final list = dark ? darkPalettes : lightPalettes;
    final id = dark ? darkPalette.value : lightPalette.value;
    final palette =
        list.firstWhere((p) => p.$1 == id, orElse: () => list.first);

    return Theme(
      data: ThemeData(
        scaffoldBackgroundColor: palette.$4,
        appBarTheme: AppBarTheme(backgroundColor: palette.$3),
        brightness: dark ? Brightness.dark : Brightness.light,
        fontFamily: 'NotoSansBengali',
        useMaterial3: true,
      ),
      child: widget.child,
    );
  }
}

/// থিম বাছাইয়ের পাতা
class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key});

  static const _options = [
    ('auto', 'অটো থিম', 'দিনে লাইট, রাতে ডার্ক', Icons.brightness_auto),
    ('system', 'সিস্টেম থিম', 'ফোনের মোড অনুযায়ী', Icons.phone_android),
    ('light', 'লাইট থিম', 'সবসময় লাইট', Icons.light_mode),
    ('dark', 'ডার্ক থিম', 'সবসময় ডার্ক', Icons.dark_mode),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('থিম পরিবর্তন করুন')),
      body: ValueListenableBuilder<String>(
        valueListenable: themeMode,
        builder: (context, mode, _) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final (value, title, subtitle, icon) in _options)
              Card(
                child: ListTile(
                  leading: Icon(icon),
                  title: Text(title),
                  subtitle: Text(subtitle),
                  trailing: Icon(
                    mode == value
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  onTap: () => setThemeMode(value),
                ),
              ),
            _swatches('লাইট থিমের রঙ', lightPalettes, lightPalette, false),
            _swatches('ডার্ক থিমের রঙ', darkPalettes, darkPalette, true),
          ],
        ),
      ),
    );
  }

  Widget _swatches(
    String title,
    List<(String, String, Color, Color)> list,
    ValueNotifier<String> selected,
    bool dark,
  ) {
    return ValueListenableBuilder<String>(
      valueListenable: selected,
      builder: (context, current, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Text(title),
          ),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            children: [
              for (final (id, name, color, _) in list)
                InkWell(
                  onTap: () => setPalette(dark, id),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: color,
                        child: current == id
                            ? const Icon(Icons.check, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(height: 4),
                      Text(name, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
