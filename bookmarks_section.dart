import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hadith_data.dart';
import 'quran_data.dart';
import 'quran_section.dart';

const String _quranKey = 'nur_quran_bookmarks';
const String hadithBookmarkKey = 'nur_hadith_bookmarks';

class BookmarksSection extends StatefulWidget {
  final void Function(String tab) setActiveTab;

  const BookmarksSection({super.key, required this.setActiveTab});

  @override
  State<BookmarksSection> createState() => _BookmarksSectionState();
}

class _BookmarksSectionState extends State<BookmarksSection> {
  List<int> _surahs = [];
  List<String> _hadiths = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    List<int> surahs = [];
    List<String> hadiths = [];
    try {
      surahs = (jsonDecode(prefs.getString(_quranKey) ?? '[]') as List)
          .map((e) => int.tryParse(e.toString()))
          .whereType<int>()
          .toList();
      hadiths = (jsonDecode(prefs.getString(hadithBookmarkKey) ?? '[]') as List)
          .map((e) => e.toString())
          .toList();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _surahs = surahs;
      _hadiths = hadiths;
      _loaded = true;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_quranKey, jsonEncode(_surahs));
    await prefs.setString(hadithBookmarkKey, jsonEncode(_hadiths));
  }

  void _removeSurah(int n) {
    setState(() => _surahs.remove(n));
    _save();
  }

  void _removeHadith(String id) {
    setState(() => _hadiths.remove(id));
    _save();
  }

  // ---------------- ব্যাকআপ / রিস্টোর ----------------
  void _backupRestore() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('ব্যাকআপ কপি করুন'),
              subtitle: const Text('লেখাটা কোথাও সেভ করে রাখুন'),
              onTap: () async {
                Navigator.of(ctx).pop();
                await Clipboard.setData(ClipboardData(
                  text: jsonEncode({'quran': _surahs, 'hadith': _hadiths}),
                ));
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ব্যাকআপ কপি হয়েছে')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.paste),
              title: const Text('রিস্টোর করুন'),
              subtitle: const Text('ব্যাকআপের লেখা পেস্ট করুন'),
              onTap: () {
                Navigator.of(ctx).pop();
                _restoreDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _restoreDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('রিস্টোর করুন'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'এখানে পেস্ট করুন'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _restore(controller.text);
            },
            child: const Text('রিস্টোর'),
          ),
        ],
      ),
    );
  }

  Future<void> _restore(String text) async {
    try {
      final data = jsonDecode(text.trim()) as Map<String, dynamic>;
      final q = (data['quran'] as List)
          .map((e) => int.tryParse(e.toString()))
          .whereType<int>();
      final h = (data['hadith'] as List).map((e) => e.toString());
      setState(() {
        _surahs = {..._surahs, ...q}.toList();
        _hadiths = {..._hadiths, ...h}.toList();
      });
      await _save();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('রিস্টোর সম্পন্ন হয়েছে')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('লেখাটি সঠিক নয়')),
      );
    }
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1F2937);
    final subColor = isDark ? Colors.white60 : Colors.grey[600];

    final surahItems = _surahs
        .map((n) => surahsList.where((s) => s.number == n))
        .where((m) => m.isNotEmpty)
        .map((m) => m.first)
        .toList();
    final hadithItems = _hadiths
        .map((id) => hadithCollection.where((h) => h.id == id))
        .where((m) => m.isNotEmpty)
        .map((m) => m.first)
        .toList();
    final isEmpty = surahItems.isEmpty && hadithItems.isEmpty;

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
              'বুকমার্ক',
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
        else if (isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 80),
            child: Column(
              children: [
                Icon(Icons.folder_outlined, size: 80, color: subColor),
                const SizedBox(height: 14),
                Text('কোন বুকমার্ক পাওয়া যায়নি।',
                    style: TextStyle(fontSize: 16, color: textColor)),
              ],
            ),
          )
        else ...[
          if (surahItems.isNotEmpty) _title('কুরআন', subColor),
          for (final s in surahItems)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.green[800],
                  child: Text('${s.number}',
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
                title: Text('${s.nameBangla} (${s.nameEnglish})'),
                subtitle: Text('${s.numberOfAyahs} আয়াত'),
                trailing: IconButton(
                  icon: const Icon(Icons.bookmark, color: Colors.amber),
                  onPressed: () => _removeSurah(s.number),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => SurahReaderPage(surah: s)),
                ),
              ),
            ),
          if (hadithItems.isNotEmpty) _title('হাদীস', subColor),
          for (final h in hadithItems)
            Card(
              child: ListTile(
                title: Text(
                  h.banglaText,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
                subtitle: Text('${h.book} (হাদিস নং ${h.hadithNumber})'),
                trailing: IconButton(
                  icon: const Icon(Icons.bookmark, color: Colors.amber),
                  onPressed: () => _removeHadith(h.id),
                ),
              ),
            ),
        ],
        const SizedBox(height: 24),
        Center(
          child: OutlinedButton(
            onPressed: _backupRestore,
            child: const Text('ব্যাকআপ / রিস্টোর করুন'),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _title(String text, Color? color) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
        child: Text(text,
            style: TextStyle(fontWeight: FontWeight.bold, color: color)),
      );
}
