import 'package:flutter/material.dart';

import 'azan_notification_service.dart';
import 'cities_data.dart';

class PrayerSettingsSection extends StatefulWidget {
  final CityLocation selectedCity;
  final void Function(CityLocation city) setSelectedCity;
  final String calculationMethod;
  final void Function(String method) setCalculationMethod;
  final bool isDarkTheme;
  final Future<void> Function()? onMuteChanged;
  final void Function(String tab) setActiveTab;

  const PrayerSettingsSection({
    super.key,
    required this.selectedCity,
    required this.setSelectedCity,
    required this.calculationMethod,
    required this.setCalculationMethod,
    required this.setActiveTab,
    this.isDarkTheme = false,
    this.onMuteChanged,
  });

  @override
  State<PrayerSettingsSection> createState() => _PrayerSettingsSectionState();
}

class _PrayerSettingsSectionState extends State<PrayerSettingsSection> {
  static const Map<String, String> _methodLabels = {
    'IslamicFoundation': 'ইসলামিক ফাউন্ডেশন বাংলাদেশ',
    'MWL': 'মুসলিম ওয়ার্ল্ড লীগ',
    'Karachi': 'ইসলামিক সায়েন্সেস করাচি',
    'ISNA': 'ইসলামিক সোসাইটি উত্তর আমেরিকা',
    'UmmAlQura': 'উম্মুল কুরা বিশ্ববিদ্যালয় মক্কা',
  };

  static const List<Map<String, String>> _prayers = [
    {'key': 'fajr', 'name': 'ফজর'},
    {'key': 'dhuhr', 'name': 'যোহর / জুম\'আ'},
    {'key': 'asr_shafi', 'name': 'আসর (শাফেয়ী)'},
    {'key': 'asr_hanafi', 'name': 'আসর (হানাফি)'},
    {'key': 'maghrib', 'name': 'মাগরিব'},
    {'key': 'isha', 'name': 'এশা'},
  ];

  Map<String, String> _voiceChoices = {};

  @override
  void initState() {
    super.initState();
    _loadVoiceChoices();
  }

  Future<void> _loadVoiceChoices() async {
    final choices =
        await AzanNotificationService.instance.getPrayerVoiceChoices();
    if (mounted) setState(() => _voiceChoices = choices);
  }

  Future<void> _setVoice(String key, String voiceId) async {
    setState(() => _voiceChoices = {..._voiceChoices, key: voiceId});
    await AzanNotificationService.instance.setPrayerVoiceChoice(key, voiceId);
    await widget.onMuteChanged?.call();
  }

  List<CityLocation> get _cities {
    final all = [...bangladeshCities, ...worldCities];
    final seen = <String>{};
    final unique = all.where((c) => seen.add(c.nameEnglish)).toList();
    final exists =
        unique.any((c) => c.nameEnglish == widget.selectedCity.nameEnglish);
    return exists ? unique : [widget.selectedCity, ...unique];
  }

  String _voiceLabel(String voiceId) {
    if (voiceId == AzanNotificationService.muteValue) return 'নিরব (মিউট)';
    for (final v in azanVoiceOptions) {
      if (v.id == voiceId) return v.labelBangla;
    }
    return voiceId;
  }

  void _pickVoice(String key, String prayerName) {
    final dark = widget.isDarkTheme;
    final current =
        _voiceChoices[key] ?? AzanNotificationService.defaultAzanVoiceId;

    showDialog(
      context: context,
      builder: (dialogContext) {
        Widget tile(String label, String id) {
          final selected = current == id;
          return InkWell(
            onTap: () {
              Navigator.of(dialogContext).pop();
              _setVoice(key, id);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: dark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 20,
                    color: selected ? Colors.green[600] : Colors.grey,
                  ),
                ],
              ),
            ),
          );
        }

        return AlertDialog(
          backgroundColor: dark ? const Color(0xFF0F172A) : Colors.white,
          title: Text(
            '$prayerName — আজান বাছাই করুন',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: dark ? Colors.white : Colors.black87,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  tile('নিরব (মিউট)', AzanNotificationService.muteValue),
                  ...azanVoiceOptions.map((v) => tile(v.labelBangla, v.id)),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('বাতিল'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.isDarkTheme;
    final textColor = dark ? Colors.white : const Color(0xFF1F2937);
    final subColor = dark ? Colors.white70 : const Color(0xFF6B7280);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: textColor),
              onPressed: () => widget.setActiveTab('profile'),
            ),
            Text(
              'নামাযের সেটিংস',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _card(
          dark,
          title: 'স্থান',
          icon: Icons.location_on,
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: widget.selectedCity.nameEnglish,
              isExpanded: true,
              dropdownColor: dark ? const Color(0xFF0F172A) : Colors.white,
              style: TextStyle(color: textColor, fontSize: 13),
              items: _cities
                  .map((c) => DropdownMenuItem(
                        value: c.nameEnglish,
                        child: Text('${c.nameBangla} (${c.nameEnglish})'),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                final found = _cities.where((c) => c.nameEnglish == value);
                if (found.isNotEmpty) widget.setSelectedCity(found.first);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        _card(
          dark,
          title: 'সময় হিসাবের পদ্ধতি',
          icon: Icons.calculate,
          child: Column(
            children: _methodLabels.entries.map((e) {
              final selected = widget.calculationMethod == e.key;
              return InkWell(
                onTap: () => widget.setCalculationMethod(e.key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.value,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                      ),
                      Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 20,
                        color: selected ? Colors.green[600] : Colors.grey,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        _card(
          dark,
          title: 'ওয়াক্ত অনুযায়ী আজান',
          icon: Icons.notifications_active,
          child: Column(
            children: _prayers.map((p) {
              final key = p['key']!;
              final choice = _voiceChoices[key] ??
                  AzanNotificationService.defaultAzanVoiceId;
              final muted = choice == AzanNotificationService.muteValue;
              return InkWell(
                onTap: () => _pickVoice(key, p['name']!),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p['name']!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _voiceLabel(choice),
                              style: TextStyle(fontSize: 11, color: subColor),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        muted
                            ? Icons.notifications_off_outlined
                            : Icons.notifications_active,
                        size: 18,
                        color: muted ? Colors.grey : Colors.green[600],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _card(
    bool dark, {
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: dark ? const Color(0xFF1E293B) : const Color(0xFFE1E6E4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: Colors.green[600]),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: dark ? Colors.white70 : const Color(0xFF4B5563),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
