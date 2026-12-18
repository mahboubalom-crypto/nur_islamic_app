import 'dart:convert';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// ==========================================================
// নতুন বয়ান যোগ করতে শুধু YouTube ভিডিওর আইডি এখানে বসান।
// লিংক youtu.be/AAAA?si=... হলে আইডি হলো AAAA।
// বক্তার নাম, ভিডিওর নাম ও ছবি অ্যাপ নিজেই YouTube থেকে আনে।
// ==========================================================
const List<String> boktaVideoIds = [
  'z39ZmVOHzpE',
  'XNVdL-cqPh8',
  '4FiZ-h2SpMs',
];

const String _cacheKey = 'nur_bokta_cache';
const String _favKey = 'nur_bokta_fav';

class _Video {
  final String id;
  final String title;
  final String author;
  final String thumb;
  const _Video(this.id, this.title, this.author, this.thumb);

  String get url => 'https://www.youtube.com/watch?v=$id';

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'author': author, 'thumb': thumb};

  factory _Video.fromJson(Map<String, dynamic> j) => _Video(
        j['id'] as String,
        j['title'] as String,
        j['author'] as String,
        j['thumb'] as String,
      );
}

Future<void> _openYoutube(BuildContext context, _Video v) async {
  try {
    await AndroidIntent(action: 'action_view', data: v.url).launch();
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ভিডিও খোলা যায়নি')),
    );
  }
}

class BoktaSection extends StatefulWidget {
  final void Function(String tab) setActiveTab;

  const BoktaSection({super.key, required this.setActiveTab});

  @override
  State<BoktaSection> createState() => _BoktaSectionState();
}

class _BoktaSectionState extends State<BoktaSection> {
  List<_Video> _videos = [];
  Set<String> _favorites = {};
  bool _loading = true;
  bool _showFavorites = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> cache = {};
    try {
      cache = Map<String, dynamic>.from(
          jsonDecode(prefs.getString(_cacheKey) ?? '{}'));
      _favorites = (jsonDecode(prefs.getString(_favKey) ?? '[]') as List)
          .map((e) => e.toString())
          .toSet();
    } catch (_) {}

    Future<_Video?> fetch(String id) async {
      if (cache[id] != null) {
        return _Video.fromJson(Map<String, dynamic>.from(cache[id]));
      }
      try {
        final uri = Uri.https('www.youtube.com', '/oembed', {
          'url': 'https://www.youtube.com/watch?v=$id',
          'format': 'json',
        });
        final res = await http.get(uri).timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) return null;
        final j = jsonDecode(utf8.decode(res.bodyBytes));
        final video = _Video(
          id,
          (j['title'] ?? '').toString(),
          (j['author_name'] ?? 'অন্যান্য').toString(),
          'https://i.ytimg.com/vi/$id/hqdefault.jpg',
        );
        cache[id] = video.toJson();
        return video;
      } catch (_) {
        return null;
      }
    }

    final results = await Future.wait(boktaVideoIds.map(fetch));
    await prefs.setString(_cacheKey, jsonEncode(cache));

    if (!mounted) return;
    setState(() {
      _videos = results.whereType<_Video>().toList();
      _loading = false;
    });
  }

  Future<void> _toggleFav(String author) async {
    setState(() {
      if (!_favorites.add(author)) _favorites.remove(author);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_favKey, jsonEncode(_favorites.toList()));
  }

  Map<String, List<_Video>> get _byAuthor {
    final map = <String, List<_Video>>{};
    for (final v in _videos) {
      map.putIfAbsent(v.author, () => []).add(v);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1F2937);
    final subColor = isDark ? Colors.white60 : Colors.grey[600];

    final authors = _byAuthor.entries.where((e) {
      if (_showFavorites && !_favorites.contains(e.key)) return false;
      return _query.isEmpty || e.key.toLowerCase().contains(_query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: textColor),
              onPressed: () => widget.setActiveTab('ilm'),
            ),
            Text('বক্তাদের তালিকা',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor)),
          ],
        ),
        TextField(
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          decoration: InputDecoration(
            hintText: 'বক্তা অনুসন্ধান',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: isDark ? const Color(0xFF0F172A) : Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _tab('সকল বক্তা', !_showFavorites, () {
              setState(() => _showFavorites = false);
            }),
            _tab('বুকমার্ক', _showFavorites, () {
              setState(() => _showFavorites = true);
            }),
          ],
        ),
        const SizedBox(height: 8),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (authors.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40),
            child: Text(
              _videos.isEmpty
                  ? 'বয়ান আনা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।'
                  : 'কোনো বক্তা পাওয়া যায়নি।',
              textAlign: TextAlign.center,
              style: TextStyle(color: subColor),
            ),
          )
        else
          for (final e in authors)
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: ListTile(
                contentPadding: const EdgeInsets.all(10),
                leading: CircleAvatar(
                  radius: 30,
                  backgroundImage: NetworkImage(e.value.first.thumb),
                ),
                title: Text(e.key, style: const TextStyle(fontSize: 15)),
                subtitle: Text('${e.value.length} টি বয়ান'),
                trailing: IconButton(
                  icon: Icon(
                    _favorites.contains(e.key)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: _favorites.contains(e.key) ? Colors.red : null,
                  ),
                  onPressed: () => _toggleFav(e.key),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _VideosPage(author: e.key, videos: e.value),
                  ),
                ),
              ),
            ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? Colors.green[700]! : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: active ? Colors.green[700] : Colors.grey,
            ),
          ),
        ),
      ),
    );
  }
}

class _VideosPage extends StatelessWidget {
  final String author;
  final List<_Video> videos;

  const _VideosPage({required this.author, required this.videos});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(author, style: const TextStyle(fontSize: 16))),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: videos.length,
        itemBuilder: (context, i) {
          final v = videos[i];
          return InkWell(
            onTap: () => _openYoutube(context, v),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(v.thumb,
                        width: 150, height: 85, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(v.title,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
