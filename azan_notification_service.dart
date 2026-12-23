import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:audioplayers/audioplayers.dart';
import 'package:hijri/hijri_calendar.dart';
import 'prayer_times.dart';
import 'cities_data.dart';
import 'app_timezone.dart';
import 'azan_alarm_screen.dart';

// ==========================================================
// AzanNotificationService
//
// অ্যাপ বন্ধ/ব্যাকগ্রাউন্ড থাকলেও নামাজের ওয়াক্ত হলে notification-এ
// আজান বাজানোর জন্য দায়ী। প্রতিদিন ৫ ওয়াক্ত (ফজর, যোহর, আসর,
// মাগরিব, এশা), আগামী ৭ দিনের জন্য একসাথে schedule করে রাখে —
// তাই অ্যাপ কয়েকদিন না খুললেও আজান আসবে।
//
// আজানের আওয়াজ আসে notification channel-এর সাউন্ড থেকে, যা
// android/app/src/main/res/raw/ ফোল্ডারের adhan_makkah.mp3,
// adhan_madina.mp3, adhan_bangladesh.mp3 ফাইল ব্যবহার করে।
// notification-এ ট্যাপ করলে আজানের পর্দা খোলে এবং audio/ ফোল্ডারের
// একই নামের ফাইল লুপে বাজে (না থাকলে audio/adhan.mp3)।
// ==========================================================
class AzanVoiceOption {
  final String id;
  final String labelBangla;
  final String rawResourceName; // res/raw/<name>.mp3 -- .mp3 ছাড়া শুধু নাম

  const AzanVoiceOption({
    required this.id,
    required this.labelBangla,
    required this.rawResourceName,
  });

  // Android-এ একবার তৈরি হওয়া channel-এর সাউন্ড বদলানো যায় না। আগে
  // কোনো channel সাউন্ড ফাইল ছাড়া তৈরি হয়ে গেলে সেটা চিরকাল নীরব
  // থেকে যায়। তাই এই নতুন (v2) id দিয়ে একদম নতুন channel বানানো হয়।
  String get channelId => 'azan_v3_channel_$id';

  // পুরনো channel id — init()-এ এগুলো মুছে ফেলা হয়।
  String get previousChannelId => 'azan_v2_channel_$id';
  String get legacyChannelId => 'azan_channel_$id';
}

const List<AzanVoiceOption> azanVoiceOptions = [
  AzanVoiceOption(
    id: 'makkah',
    labelBangla: 'মক্কা শরীফ',
    rawResourceName: 'adhan_makkah',
  ),
  AzanVoiceOption(
    id: 'madina',
    labelBangla: 'মদিনা শরীফ',
    rawResourceName: 'adhan_madina',
  ),
  AzanVoiceOption(
    id: 'bangladesh',
    labelBangla: 'বাংলাদেশি মুয়াজ্জিন',
    rawResourceName: 'adhan_bangladesh',
  ),
];

class AzanNotificationService {
  AzanNotificationService._();
  static final AzanNotificationService instance = AzanNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  // main.dart থেকে সেট হবে — payload পাওয়ার পর এই navigator দিয়েই
  // AzanAlarmScreen push করা হবে।
  GlobalKey<NavigatorState>? navigatorKey;

  // prefix = '' — এই প্রজেক্টে ফোল্ডার আছে 'audio/'-তে, ডিফল্ট 'assets/audio/'
  // এ নয় (prayer_section.dart-এও একই ভাবে করা আছে)।
  final AudioPlayer _alarmPlayer = AudioPlayer()..audioCache.prefix = '';
  bool _isAlarmPlaying = false;

  // আজানের পর্দা খোলার পর এতক্ষণ (সেকেন্ড) পরে নিজে থেকে বন্ধ হয়ে যাবে,
  // আর আজানের সাউন্ডও থেমে যাবে। কমাতে/বাড়াতে শুধু এই সংখ্যাটা বদলান।
  static const int azanScreenAutoCloseSeconds = 180;
  Timer? _autoCloseTimer;

  bool _initialized = false;

  static const String channelName = 'আযান';
  static const String channelDesc = 'নামাজের সময় আযান নোটিফিকেশন';
  static const String prefsPrayerChoiceKey = 'nur_prayer_azan_choice';
  static const String defaultAzanVoiceId = 'madina';
  static const String muteValue = 'none';
  static const String debugScheduleLogKey = 'nur_azan_debug_schedule_log';
  static const String debugPlayLogKey = 'nur_azan_debug_play_log';

  // নির্দিষ্ট ভয়েস ফাইল (audio/adhan_xxx.mp3) না পাওয়া গেলে এই ফাইলটা
  // বাজবে।
  static const String fallbackAzanAsset = 'audio/adhan.mp3';

  // আগামী কত দিনের আজান আগে থেকে schedule করে রাখা হবে।
  static const int azanScheduleDays = 7;

  // আজানের notification-এর ID এই রেঞ্জে রাখা হয়, যাতে অ্যালার্ম ঘড়ির
  // notification-এর ID-এর সাথে ধাক্কা না লাগে। ID = base + দিন*10 + ওয়াক্ত।
  static const int azanNotificationIdBase = 50000;
  static const int azanTestNotificationId = 59999;

  Future<void> init() async {
    if (_initialized) return;

    await initAppTimezone();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        _handleNotificationPayload(response.payload);
      },
    );

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    // প্রতিটা আজান ভয়েসের জন্য আলাদা channel। পুরনো channel মুছে নতুন
    // (v2) channel বানানো হয়, যাতে সাউন্ড ফাইল থেকে ঠিকঠাক নেওয়া হয়।
    for (final voice in azanVoiceOptions) {
      await androidImpl?.deleteNotificationChannel(voice.legacyChannelId);
      await androidImpl?.deleteNotificationChannel(voice.previousChannelId);

      final channel = AndroidNotificationChannel(
        voice.channelId,
        '$channelName (${voice.labelBangla})',
        description: channelDesc,
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(voice.rawResourceName),
        // অ্যালার্ম স্ট্রিমে বাজে — ফোন সাইলেন্ট/ভাইব্রেট মোডে থাকলেও আজান বাজবে
        // (শুধু অ্যালার্মের ভলিউম ০ বা Do Not Disturb-এ অ্যালার্ম বন্ধ থাকলে নয়)।
        audioAttributesUsage: AudioAttributesUsage.alarm,
      );
      await androidImpl?.createNotificationChannel(channel);
    }

    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();

    // আজানের সময় ফোনের স্ক্রিন নিজে থেকে জ্বলবে না (fullScreenIntent
    // ব্যবহার করা হয় না), তাই full-screen পারমিশন চাওয়ার দরকার নেই।

    _initialized = true;
  }

  // ==========================================================
  // অ্যাপ বন্ধ অবস্থায় (terminated) notification ট্যাপ করে অ্যাপ খোলা
  // হলে সাধারণ callback কাজ করে না — main()-এ app শুরু হওয়ার পর এই
  // মেথডটা কল করে চেক করতে হয় অ্যাপ কোনো notification ট্যাপ করে খোলা
  // হয়েছে কিনা।
  // ==========================================================
  Future<void> checkAppLaunchFromNotification() async {
    if (!_initialized) await init();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details != null &&
        details.didNotificationLaunchApp &&
        details.notificationResponse?.payload != null) {
      // এক ফ্রেম পরে চালানো — যাতে navigatorKey-এর widget tree রেডি থাকে।
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleNotificationPayload(details.notificationResponse!.payload);
      });
    }
  }

  // ==========================================================
  // আসরের জন্য একটাই আজান: হানাফি চালু থাকলে হানাফি, নইলে শাফেয়ী।
  // এতে প্রতিদিন ঠিক ৫ বার আজান আসে, আসরে দুইবার না।
  // ==========================================================
  String _effectiveAsrKey(Map<String, String> choices) {
    final hanafiChoice = choices['asr_hanafi'] ?? defaultAzanVoiceId;
    return hanafiChoice != muteValue ? 'asr_hanafi' : 'asr_shafi';
  }

  // ==========================================================
  // notification-এর payload (prayer key + ভয়েস) থেকে আসল প্রেয়ার
  // টাইম হিসাব করে AzanAlarmScreen পুশ করে, আর আজানের সাউন্ড লুপে
  // বাজানো শুরু করে। কিছুক্ষণ (azanScreenAutoCloseSeconds) পর পর্দা
  // ও সাউন্ড নিজে থেকে বন্ধ হয়ে যায়।
  // ==========================================================
  Future<void> _handleNotificationPayload(String? payload) async {
    if (payload == null) return;
    final nav = navigatorKey?.currentState;
    if (nav == null) return;

    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final prayerKey = data['key'] as String;
      final nameBangla = data['nameBangla'] as String;
      final voiceRaw = data['voiceRaw'] as String? ?? 'adhan_madina';

      final prefs = await SharedPreferences.getInstance();
      final savedCityStr = prefs.getString('nur_city');
      final calcMethod =
          prefs.getString('nur_calc_method') ?? 'IslamicFoundation';

      final city = savedCityStr != null
          ? CityLocation.fromJson(jsonDecode(savedCityStr))
          : defaultCity;

      final today =
          calculatePrayerTimes(city.lat, city.lng, method: calcMethod);

      final prayerTimeMap = {
        'fajr': today.fajr,
        'dhuhr': today.dhuhr,
        'asr_shafi': today.asr,
        'asr_hanafi': today.asrHanafi,
        'maghrib': today.maghrib,
        'isha': today.isha,
      };
      final orderedNames = {
        'fajr': 'ফজর',
        'dhuhr': 'যোহর',
        'asr_shafi': 'আসর',
        'asr_hanafi': 'আসর',
        'maghrib': 'মাগরিব',
        'isha': 'এশা',
      };

      // ৫ ওয়াক্তের ক্রম — আসরের জায়গায় যেটা সত্যিই schedule হয়েছে সেটা।
      final choices = await getPrayerVoiceChoices();
      final asrKey = _effectiveAsrKey(choices);
      final orderedKeys = ['fajr', 'dhuhr', asrKey, 'maghrib', 'isha'];
      final currentKey = prayerKey.startsWith('asr') ? asrKey : prayerKey;

      final currentIndex = orderedKeys.indexOf(currentKey);
      final nextKey = orderedKeys[(currentIndex + 1) % orderedKeys.length];

      final now = DateTime.now();
      final currentTimeStr =
          '${_toBanglaNumber(now.hour.toString().padLeft(2, '0'))}:${_toBanglaNumber(now.minute.toString().padLeft(2, '0'))}';

      const banglaMonths = [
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
        'ডিসেম্বর',
      ];
      final gregorianDateStr =
          'আজ ${_toBanglaNumber(now.day.toString())} ${banglaMonths[now.month - 1]}, ${_toBanglaNumber(now.year.toString())}';

      final hijri = HijriCalendar.fromDate(now);
      final hijriDateStr =
          '${_toBanglaNumber(hijri.hDay.toString())} ${hijri.longMonthName} ${_toBanglaNumber(hijri.hYear.toString())} হিজরি';

      await playAlarmLoop(voiceRaw);

      final route = MaterialPageRoute<void>(
        builder: (_) => AzanAlarmScreen(
          prayerNameBangla: nameBangla,
          currentTimeStr: currentTimeStr,
          gregorianDateStr: gregorianDateStr,
          hijriDateStr: hijriDateStr,
          cityName: city.nameEnglish,
          waqtTimeStr: prayerTimeMap[prayerKey] ?? '',
          adjustmentStr: '০ মিনিট',
          alarmTimeStr: prayerTimeMap[prayerKey] ?? '',
          hadithQuote: 'নামায হলো জান্নাতের চাবি।',
          hadithSource: 'সুনানে তিরমিজি',
          nextPrayerNameBangla: orderedNames[nextKey] ?? '',
          nextPrayerTimeStr: prayerTimeMap[nextKey] ?? '',
          onDismiss: () async {
            _autoCloseTimer?.cancel();
            await stopAlarmLoop();
            if (nav.canPop()) nav.pop();
          },
        ),
      );

      nav.push(route);

      // কিছুক্ষণ পর নিজে থেকে বন্ধ: সাউন্ড থামে, আর পর্দাটা এখনো খোলা
      // থাকলে শুধু ওই পর্দাটাই সরানো হয় (অন্য কোনো পাতা বন্ধ হয় না)।
      _autoCloseTimer?.cancel();
      _autoCloseTimer = Timer(
        const Duration(seconds: azanScreenAutoCloseSeconds),
        () async {
          await stopAlarmLoop();
          if (route.isActive) nav.removeRoute(route);
        },
      );
    } catch (_) {
      // payload parse ব্যর্থ হলে চুপচাপ ইগনোর — সাধারণ notification-ই থেকে যাবে।
    }
  }

  // ==========================================================
  // আজানের mp3 (audio/<name>.mp3) লুপে বাজানো শুরু করে, ব্যবহারকারী
  // বন্ধ না করা পর্যন্ত (বা auto-close সময় পর্যন্ত) চলতেই থাকবে।
  // নির্দিষ্ট ভয়েস ফাইল না পেলে audio/adhan.mp3-তে fallback করে, আর কী
  // হলো সেটা debug log-এ লিখে রাখে।
  // ==========================================================
  Future<void> playAlarmLoop(String rawResourceName) async {
    if (_isAlarmPlaying) return;
    _isAlarmPlaying = true;

    final playLog = <String>['Play চেষ্টা: ${DateTime.now()}'];

    try {
      // অ্যালার্ম স্ট্রিম — সাইলেন্ট মোডেও বাজে।
      await _alarmPlayer.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: false,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.alarm,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
      await _alarmPlayer.setReleaseMode(ReleaseMode.loop);
    } catch (e) {
      playLog.add('Audio context সেট ব্যর্থ: $e');
    }

    final candidates = <String>[
      'audio/$rawResourceName.mp3',
      fallbackAzanAsset,
    ];

    var started = false;
    for (final path in candidates) {
      try {
        await _alarmPlayer.play(AssetSource(path));
        playLog.add('✅ বাজছে: $path');
        started = true;
        break;
      } catch (e) {
        playLog.add('❌ ব্যর্থ: $path — $e');
      }
    }

    if (!started) {
      _isAlarmPlaying = false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(debugPlayLogKey, playLog.join('\n'));
    } catch (_) {}
  }

  Future<void> stopAlarmLoop() async {
    if (!_isAlarmPlaying) return;
    _isAlarmPlaying = false;
    try {
      await _alarmPlayer.stop();
    } catch (_) {}
  }

  // ==========================================================
  // প্রতিটা ওয়াক্তের জন্য আলাদা আলাদা আজান ভয়েস (বা মিউট) সিলেক্ট
  // করার জন্য। key: prayer key ('fajr', 'dhuhr', 'asr_shafi',
  // 'asr_hanafi', 'maghrib', 'isha') → value: voice id অথবা 'none'
  // (মিউট)। কোনো key না থাকলে ডিফল্ট ভয়েস ধরা হয়।
  // ==========================================================
  Future<Map<String, String>> getPrayerVoiceChoices() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(prefsPrayerChoiceKey);
    if (saved == null) return {};
    try {
      final decoded = jsonDecode(saved) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  Future<String> getPrayerVoiceChoice(String prayerKey) async {
    final choices = await getPrayerVoiceChoices();
    return choices[prayerKey] ?? defaultAzanVoiceId;
  }

  Future<void> setPrayerVoiceChoice(String prayerKey, String voiceId) async {
    final prefs = await SharedPreferences.getInstance();
    final choices = await getPrayerVoiceChoices();
    choices[prayerKey] = voiceId;
    await prefs.setString(prefsPrayerChoiceKey, jsonEncode(choices));
  }

  // ==========================================================
  // শুধু আজানের notification বাতিল করে — যেগুলোর payload-এ 'voiceRaw'
  // আছে। অ্যালার্ম ঘড়ির notification ছোঁয়া হয় না।
  // ==========================================================
  Future<int> _cancelAzanNotifications() async {
    var cancelled = 0;
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      final payload = request.payload;
      if (payload == null) continue;
      try {
        final data = jsonDecode(payload);
        if (data is Map && data.containsKey('voiceRaw')) {
          await _plugin.cancel(request.id);
          cancelled++;
        }
      } catch (_) {
        // payload JSON না হলে (যেমন অ্যালার্মের সাধারণ id) ছোঁয়া হয় না।
      }
    }
    return cancelled;
  }

  // ==========================================================
  // আগামী ৭ দিনের প্রতিদিনের ৫ ওয়াক্তের notification schedule করে।
  // প্রতিবার app open/city change/mute toggle হলে এটা কল করা উচিত —
  // পুরনো আজানের schedule বাতিল করে নতুন করে বসায়।
  //
  // পুরো বডি try-catch দিয়ে মোড়া, যাতে মাঝপথে crash হলেও সেটা debug
  // log-এ সেভ হয়।
  // ==========================================================
  Future<void> scheduleUpcomingPrayers({
    required double lat,
    required double lng,
    required String calculationMethod,
  }) async {
    final logLines = <String>[
      'Schedule শুরু: ${DateTime.now()}',
    ];

    try {
      if (!_initialized) await init();

      final cancelledCount = await _cancelAzanNotifications();
      logLines.add('পুরনো আজান schedule বাতিল: $cancelledCount টি');

      final choices = await getPrayerVoiceChoices();
      final asrKey = _effectiveAsrKey(choices);
      var scheduledCount = 0;

      for (var day = 0; day < azanScheduleDays; day++) {
        final times = calculatePrayerTimes(
          lat,
          lng,
          method: calculationMethod,
          date: DateTime.now().add(Duration(days: day)),
        );

        // প্রতিদিন ঠিক ৫টা ওয়াক্ত — আসর একবারই।
        final entries = <Map<String, String>>[
          {'key': 'fajr', 'name': 'ফজর', 'time': times.fajr},
          {'key': 'dhuhr', 'name': 'যোহর', 'time': times.dhuhr},
          {
            'key': asrKey,
            'name': 'আসর',
            'time': asrKey == 'asr_hanafi' ? times.asrHanafi : times.asr,
          },
          {'key': 'maghrib', 'name': 'মাগরিব', 'time': times.maghrib},
          {'key': 'isha', 'name': 'এশা', 'time': times.isha},
        ];

        for (var i = 0; i < entries.length; i++) {
          final entry = entries[i];
          final key = entry['key']!;
          final name = entry['name']!;
          final label = '$name(day$day)';

          final choice = choices[key] ?? defaultAzanVoiceId;
          if (choice == muteValue) {
            logLines.add('$label: মিউট (skip)');
            continue;
          }

          final voice = azanVoiceOptions.firstWhere(
            (v) => v.id == choice,
            orElse: () => azanVoiceOptions.first,
          );

          final timeStr = entry['time']!;
          final scheduled = _resolveScheduledTime(timeStr, addDays: day);
          if (scheduled == null) {
            logLines.add('$label: সময় parse ব্যর্থ ("$timeStr") — skip');
            continue;
          }

          if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) {
            logLines.add('$label: $scheduled পার হয়ে গেছে — skip');
            continue;
          }

          // fullScreenIntent ইচ্ছাকৃতভাবে নেই — স্ক্রিন বন্ধ থাকলে জ্বলবে না,
          // শুধু আওয়াজ ও নোটিফিকেশন আসবে।
          final details = NotificationDetails(
            android: AndroidNotificationDetails(
              voice.channelId,
              '$channelName (${voice.labelBangla})',
              channelDescription: channelDesc,
              importance: Importance.max,
              priority: Priority.high,
              sound: RawResourceAndroidNotificationSound(voice.rawResourceName),
              playSound: true,
              audioAttributesUsage: AudioAttributesUsage.alarm,
              category: AndroidNotificationCategory.alarm,
            ),
          );

          final payload = jsonEncode({
            'key': key,
            'nameBangla': name,
            'voiceRaw': voice.rawResourceName,
          });

          final notificationId = azanNotificationIdBase + day * 10 + i;
          final title = '$name নামাজের সময় হয়েছে';
          const body = 'আযান শুরু হয়েছে — নামাজের জন্য প্রস্তুত হোন';

          try {
            await _plugin.zonedSchedule(
              notificationId,
              title,
              body,
              scheduled,
              details,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              payload: payload,
            );
            scheduledCount++;
            logLines.add('$label: exact @ $scheduled');
          } catch (e) {
            // Exact alarm permission না থাকলে exception আসে — তখন approximate
            // সময়ে হলেও notification যাতে আসে, সেজন্য inexact fallback।
            try {
              await _plugin.zonedSchedule(
                notificationId,
                title,
                body,
                scheduled,
                details,
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                uiLocalNotificationDateInterpretation:
                    UILocalNotificationDateInterpretation.absoluteTime,
                payload: payload,
              );
              scheduledCount++;
              logLines.add('$label: inexact @ $scheduled (exact error: $e)');
            } catch (e2) {
              logLines.add(
                  '$label: FAILED @ $scheduled — exact=[$e] inexact=[$e2]');
            }
          }
        }
      }

      logLines
          .add('Schedule সম্পন্ন ✅ — মোট $scheduledCount টি আজান বসানো হলো');
    } catch (e, stack) {
      // এখানে ধরা পড়লে বোঝা যাবে ঠিক কোথায় পুরো ফাংশনটা crash করেছে।
      logLines.add('❌ CRASH: $e');
      logLines
          .add('Stack: ${stack.toString().split('\n').take(5).join(' | ')}');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(debugScheduleLogKey, logLines.join('\n'));
  }

  // ==========================================================
  // ডিবাগ — সর্বশেষ schedule এবং সর্বশেষ সাউন্ড বাজানোর লগ।
  // ==========================================================
  Future<String> getDebugScheduleLog() async {
    final prefs = await SharedPreferences.getInstance();
    final scheduleLog =
        prefs.getString(debugScheduleLogKey) ?? 'এখনো কোনো schedule log নেই।';
    final playLog = prefs.getString(debugPlayLogKey) ??
        'এখনো আজানের সাউন্ড বাজানোর কোনো চেষ্টা হয়নি।';
    return '$scheduleLog\n\n--- সাউন্ড বাজানোর লগ ---\n$playLog';
  }

  tz.TZDateTime? _resolveScheduledTime(String timeStr, {int addDays = 0}) {
    final parts = timeStr.trim().split(' ');
    if (parts.length < 2) return null;

    final hm = parts[0].split(':');
    if (hm.length < 2) return null;

    int hour = int.tryParse(hm[0]) ?? -1;
    final minute = int.tryParse(hm[1]) ?? -1;

    if (hour < 0 || minute < 0) return null;

    final period = parts[1].toUpperCase();

    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;

    final now = tz.TZDateTime.now(tz.local);

    return tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day + addDays,
      hour,
      minute,
    );
  }

  // ==========================================================
  // ডিবাগ/টেস্ট — নামাজের সময়ের জন্য অপেক্ষা না করে, এখনই ৩০ সেকেন্ড
  // পরে একটা নোটিফিকেশন schedule করে। কাজ করছে কিনা দ্রুত যাচাই করতে।
  // return: 'exact' | 'inexact' | অথবা 'failed: ...' (আসল error সহ)
  // ==========================================================
  Future<String> scheduleTestNotification() async {
    if (!_initialized) await init();

    final scheduled =
        tz.TZDateTime.now(tz.local).add(const Duration(seconds: 30));

    final voice = azanVoiceOptions.firstWhere((v) => v.id == 'madina');
    final testPayload = jsonEncode({
      'key': 'dhuhr',
      'nameBangla': 'টেস্ট ওয়াক্ত',
      'voiceRaw': voice.rawResourceName,
    });

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        voice.channelId,
        '$channelName (${voice.labelBangla})',
        channelDescription: channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        sound: RawResourceAndroidNotificationSound(voice.rawResourceName),
        playSound: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
      ),
    );

    try {
      await _plugin.zonedSchedule(
        azanTestNotificationId,
        'টেস্ট নোটিফিকেশন',
        'এটা এসেছে মানে scheduling ঠিকমতো কাজ করছে (exact)',
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: testPayload,
      );
      return 'exact';
    } catch (e) {
      try {
        await _plugin.zonedSchedule(
          azanTestNotificationId,
          'টেস্ট নোটিফিকেশন',
          'এটা এসেছে মানে scheduling কাজ করছে (inexact — exact alarm permission অন করো)',
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: testPayload,
        );
        return 'inexact';
      } catch (e2) {
        return 'failed: exact=[$e] inexact=[$e2]';
      }
    }
  }

  // শুধু আজানের notification বাতিল করে (অ্যালার্ম ঘড়ির notification অক্ষত)।
  Future<void> cancelAll() async {
    await _cancelAzanNotifications();
  }

  // ==========================================================
  // ইংরেজি সংখ্যাকে বাংলা সংখ্যায় রূপান্তর করে (তারিখ/সময় দেখানোর জন্য)।
  // ==========================================================
  String _toBanglaNumber(String number) {
    const en = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    var result = number;
    for (var i = 0; i < en.length; i++) {
      result = result.replaceAll(en[i], bn[i]);
    }
    return result;
  }
}
