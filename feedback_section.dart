import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _feedbackKey = 'nur_feedback';

class FeedbackSection extends StatefulWidget {
  final void Function(String tab) setActiveTab;

  const FeedbackSection({super.key, required this.setActiveTab});

  @override
  State<FeedbackSection> createState() => _FeedbackSectionState();
}

class _FeedbackSectionState extends State<FeedbackSection> {
  final _controller = TextEditingController();
  int _rating = 0;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final list = jsonDecode(prefs.getString(_feedbackKey) ?? '[]');
      if (list is List && mounted) {
        setState(() {
          _items = list.map((e) => Map<String, dynamic>.from(e)).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_feedbackKey, jsonEncode(_items));
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (_rating == 0 && text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('রেটিং বা মতামত লিখুন')),
      );
      return;
    }

    setState(() {
      _items.insert(0, {
        'rating': _rating,
        'text': text,
        'date': _date(DateTime.now()),
      });
      _rating = 0;
      _controller.clear();
    });
    await _save();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ফিডব্যাক সেভ হয়েছে')),
    );
  }

  Future<void> _delete(int index) async {
    setState(() => _items.removeAt(index));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1F2937);
    final subColor = isDark ? Colors.white60 : Colors.grey[600];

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
              'ফিডব্যাক',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text('অ্যাপটি কেমন লাগছে?', style: TextStyle(color: textColor)),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                onPressed: () => setState(() => _rating = i),
                icon: Icon(
                  i <= _rating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 32,
                ),
              ),
          ],
        ),
        TextField(
          controller: _controller,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'আপনার মতামত লিখুন...',
            filled: true,
            fillColor: isDark ? const Color(0xFF0F172A) : Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.green[700]),
          onPressed: _submit,
          child: const Text('সেভ করুন'),
        ),
        const SizedBox(height: 6),
        Text(
          'ফিডব্যাক শুধু এই ফোনেই সেভ থাকবে।',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: subColor),
        ),
        if (_items.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 4, 6),
            child: Text(
              'সেভ করা ফিডব্যাক',
              style: TextStyle(fontWeight: FontWeight.bold, color: subColor),
            ),
          ),
          for (var i = 0; i < _items.length; i++)
            Card(
              child: ListTile(
                title: Row(
                  children: [
                    for (var s = 1; s <= 5; s++)
                      Icon(
                        s <= (_items[i]['rating'] as int)
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                        size: 16,
                      ),
                    const Spacer(),
                    Text('${_items[i]['date']}',
                        style: const TextStyle(fontSize: 11)),
                  ],
                ),
                subtitle: (_items[i]['text'] as String).isEmpty
                    ? null
                    : Text(_items[i]['text'] as String),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(i),
                ),
              ),
            ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}
