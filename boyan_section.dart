import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// একটি বয়ানের তথ্য
class BoyanItem {
  final String title;
  final String speaker;
  final String audioUrl;
  final IconData icon;

  const BoyanItem({
    required this.title,
    required this.speaker,
    required this.audioUrl,
    required this.icon,
  });
}

/// বয়ান তালিকা (আপাতত একজন বক্তার ৫টি রিয়েল বয়ান — archive.org থেকে)
final List<BoyanItem> boyanList = [
  const BoyanItem(
    title: 'নবী মুহাম্মদ (সা.)-এর জীবনী',
    speaker: 'মিজানুর রহমান আজহারী',
    icon: Icons.mosque_outlined,
    audioUrl:
        'https://archive.org/download/mizanurrahmanazharimahfilaudiocollection1/Biography_of_Prophet_Muhammad_By_Mizanur_Rahman_Azhari.mp3',
  ),
  const BoyanItem(
    title: 'কিয়ামতের ময়দান',
    speaker: 'মিজানুর রহমান আজহারী',
    icon: Icons.wb_twilight,
    audioUrl:
        'https://archive.org/download/mizanurrahmanazharimahfilaudiocollection1/Kiyamoter_Moydan_By_Mizanur_Rahman_Azhari.mp3',
  ),
  const BoyanItem(
    title: 'কুরআনের জন্য মৃত্যু',
    speaker: 'মিজানুর রহমান আজহারী',
    icon: Icons.menu_book,
    audioUrl:
        'https://archive.org/download/mizanurrahmanazharimahfilaudiocollection1/Quraner_Jonno_Moron_By_Mizanur_Rahman_Azhari.mp3',
  ),
  const BoyanItem(
    title: 'স্বামী স্ত্রীর সম্পর্ক',
    speaker: 'মিজানুর রহমান আজহারী',
    icon: Icons.favorite_border,
    audioUrl:
        'https://archive.org/download/mizanurrahmanazharimahfilaudiocollection1/Shami_Strir_Shomporke_By_Mizanur_Rahman_Azhari.mp3',
  ),
  const BoyanItem(
    title: 'সূরা যিলযাল তাফসীর',
    speaker: 'মিজানুর রহমান আজহারী',
    icon: Icons.auto_awesome,
    audioUrl:
        'https://archive.org/download/mizanurrahmanazharimahfilaudiocollection1/Tafsir_of_Surah_Zilzal_By_Mizanur_Rahman_Azhari.mp3',
  ),
];

// ==========================================================
// ডাউনলোড — ফোনে ফাইল রাখা, দেখা ও মোছা।
// অর্ধেক ডাউনলোড হলে ফাইলটা রাখা হয় না (.part ফাইল মুছে যায়)।
// ==========================================================
class BoyanDownloads {
  static String _name(BoyanItem i) => Uri.parse(i.audioUrl)
      .pathSegments
      .last
      .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  static Future<File?> file(BoyanItem i) async {
    if (kIsWeb) return null;
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/boyan/${_name(i)}');
  }

  static Future<bool> exists(BoyanItem i) async {
    try {
      final f = await file(i);
      return f != null && await f.exists();
    } catch (_) {
      return false;
    }
  }

  static Future<void> download(
    BoyanItem i,
    void Function(double) onProgress,
  ) async {
    final f = await file(i);
    if (f == null) throw Exception('এই সুবিধা শুধু ফোনে চলে');
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.part');
    final client = http.Client();

    try {
      final res = await client.send(http.Request('GET', Uri.parse(i.audioUrl)));
      if (res.statusCode != 200) throw Exception('সার্ভার ${res.statusCode}');
      final total = res.contentLength ?? 0;
      var got = 0;
      final sink = tmp.openWrite();
      try {
        await for (final chunk in res.stream) {
          sink.add(chunk);
          got += chunk.length;
          if (total > 0) onProgress(got / total);
        }
      } finally {
        await sink.close();
      }
      await tmp.rename(f.path);
    } catch (e) {
      if (await tmp.exists()) await tmp.delete();
      rethrow;
    } finally {
      client.close();
    }
  }

  static Future<void> delete(BoyanItem i) async {
    final f = await file(i);
    if (f != null && await f.exists()) await f.delete();
  }
}

class BoyanSection extends StatefulWidget {
  const BoyanSection({super.key});

  @override
  State<BoyanSection> createState() => _BoyanSectionState();
}

class _BoyanSectionState extends State<BoyanSection> {
  final Set<String> _downloaded = {};
  final Map<String, double> _progress = {};

  @override
  void initState() {
    super.initState();
    _checkDownloaded();
  }

  Future<void> _checkDownloaded() async {
    for (final item in boyanList) {
      if (await BoyanDownloads.exists(item)) _downloaded.add(item.audioUrl);
    }
    if (mounted) setState(() {});
  }

  Future<void> _download(BoyanItem item) async {
    setState(() => _progress[item.audioUrl] = 0);
    try {
      await BoyanDownloads.download(item, (p) {
        if (mounted) setState(() => _progress[item.audioUrl] = p);
      });
      _downloaded.add(item.audioUrl);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ডাউনলোড হয়নি: $e')),
        );
      }
    }
    if (mounted) setState(() => _progress.remove(item.audioUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        const SizedBox(height: 16),
        ...boyanList.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildBoyanCard(context, item),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF064E3B),
            Color(0xFF0F2E2A),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.mic_none_outlined,
                color: Colors.amber,
                size: 25,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'বয়ান',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'ইসলামিক বয়ান শুনুন',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _downloadIcon(BoyanItem item) {
    final progress = _progress[item.audioUrl];
    if (progress != null) {
      return SizedBox(
        width: 26,
        height: 26,
        child: CircularProgressIndicator(
          value: progress > 0 ? progress : null,
          strokeWidth: 2.5,
          color: Colors.teal[300],
        ),
      );
    }
    if (_downloaded.contains(item.audioUrl)) {
      return const Icon(Icons.check_circle, color: Colors.green, size: 26);
    }
    return InkWell(
      onTap: () => _download(item),
      child: Icon(Icons.download_for_offline_outlined,
          color: Colors.grey[400], size: 26),
    );
  }

  Widget _buildBoyanCard(BuildContext context, BoyanItem item) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BoyanPlayerPage(item: item),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.grey[700]!,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.teal[900],
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.teal[700]!,
                ),
              ),
              child: Icon(
                item.icon,
                color: Colors.teal[300],
                size: 25,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.speaker,
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            _downloadIcon(item),
            const SizedBox(width: 10),
            Icon(
              Icons.play_circle_outline,
              color: Colors.grey[400],
              size: 26,
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================================
// ডাউনলোডকৃত বয়ান — প্রোফাইল থেকে খোলে
// ==========================================================
class DownloadedBoyanSection extends StatefulWidget {
  final void Function(String tab) setActiveTab;

  const DownloadedBoyanSection({super.key, required this.setActiveTab});

  @override
  State<DownloadedBoyanSection> createState() => _DownloadedBoyanSectionState();
}

class _DownloadedBoyanSectionState extends State<DownloadedBoyanSection> {
  List<BoyanItem> _items = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = <BoyanItem>[];
    for (final item in boyanList) {
      if (await BoyanDownloads.exists(item)) list.add(item);
    }
    if (!mounted) return;
    setState(() {
      _items = list;
      _loaded = true;
    });
  }

  Future<void> _delete(BoyanItem item) async {
    await BoyanDownloads.delete(item);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1F2937);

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
              'ডাউনলোডকৃত বয়ান',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
        if (!_loaded)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 80),
            child: Column(
              children: [
                Icon(Icons.download_for_offline_outlined,
                    size: 80, color: textColor.withValues(alpha: 0.4)),
                const SizedBox(height: 14),
                Text(
                  kIsWeb
                      ? 'ডাউনলোড শুধু ফোনে চলে।'
                      : 'কোনো ডাউনলোডকৃত বয়ান নেই।',
                  style: TextStyle(fontSize: 16, color: textColor),
                ),
              ],
            ),
          )
        else
          for (final item in _items)
            Card(
              child: ListTile(
                leading: Icon(item.icon, color: Colors.teal),
                title: Text(item.title, style: const TextStyle(fontSize: 14)),
                subtitle: Text(item.speaker),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(item),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BoyanPlayerPage(item: item),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

/// বয়ান প্লেয়ার পেজ — ডাউনলোড করা থাকলে ফোনের ফাইল থেকে চলে
class BoyanPlayerPage extends StatefulWidget {
  final BoyanItem item;

  const BoyanPlayerPage({super.key, required this.item});

  @override
  State<BoyanPlayerPage> createState() => _BoyanPlayerPageState();
}

class _BoyanPlayerPageState extends State<BoyanPlayerPage> {
  final AudioPlayer _player = AudioPlayer();

  PlayerState _playerState = PlayerState.stopped;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _playerState = state);
    });

    _player.onDurationChanged.listen((duration) {
      if (!mounted) return;
      setState(() => _duration = duration);
    });

    _player.onPositionChanged.listen((position) {
      if (!mounted) return;
      setState(() => _position = position);
    });

    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() => _position = Duration.zero);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    setState(() => _errorMessage = null);

    try {
      if (_playerState == PlayerState.playing) {
        await _player.pause();
      } else if (_playerState == PlayerState.paused) {
        await _player.resume();
      } else {
        setState(() => _isLoading = true);
        final f = await BoyanDownloads.file(widget.item);
        final local = (f != null && await f.exists()) ? f.path : null;
        await _player.play(
          local != null
              ? DeviceFileSource(local)
              : UrlSource(widget.item.audioUrl),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage =
            'অডিও চালাতে সমস্যা হয়েছে। ইন্টারনেট সংযোগ পরীক্ষা করুন।';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _playerState == PlayerState.playing;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF042F2E),
        foregroundColor: Colors.white,
        title: Text(
          widget.item.title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: Colors.teal[900],
                shape: BoxShape.circle,
                border: Border.all(color: Colors.teal[700]!),
              ),
              child: Icon(
                widget.item.icon,
                color: Colors.teal[200],
                size: 60,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              widget.item.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.item.speaker,
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 30),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                ),
              ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                min: 0,
                max: _duration.inSeconds > 0
                    ? _duration.inSeconds.toDouble()
                    : 1,
                value: _position.inSeconds
                    .clamp(0, _duration.inSeconds)
                    .toDouble(),
                activeColor: Colors.teal[300],
                inactiveColor: Colors.grey[800],
                onChanged: (value) {
                  _player.seek(Duration(seconds: value.toInt()));
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDuration(_position),
                    style: TextStyle(color: Colors.grey[400], fontSize: 12),
                  ),
                  Text(
                    _formatDuration(_duration),
                    style: TextStyle(color: Colors.grey[400], fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: _isLoading ? null : _togglePlayPause,
              borderRadius: BorderRadius.circular(50),
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.teal[700],
                  shape: BoxShape.circle,
                ),
                child: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(22),
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Icon(
                        isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 38,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
