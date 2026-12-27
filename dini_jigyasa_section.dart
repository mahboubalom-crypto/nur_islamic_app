import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';

// ==========================================================
// প্রশ্নোত্তর তালিকা — নতুন উত্তর যোগ করতে নিচের তালিকায় একটা
// DiniItem যোগ করুন। শুধু কোনো আলেম বা নির্ভরযোগ্য কিতাব থেকে
// যাচাই করা উত্তর বসান, আর উৎস (source) অবশ্যই লিখুন।
// ==========================================================
class DiniItem {
  final String category;
  final String question;
  final String answer;
  final String source;

  const DiniItem({
    required this.category,
    required this.question,
    required this.answer,
    required this.source,
  });
}

const List<DiniItem> diniItems = [
  DiniItem(
    category: 'ঈমান ও ইসলাম',
    question: 'ইসলামের পাঁচটি স্তম্ভ কী কী?',
    answer: '১. আল্লাহ ছাড়া কোনো ইলাহ নেই এবং মুহাম্মাদ (সা.) আল্লাহর রাসূল — '
        'এই সাক্ষ্য দেওয়া\n'
        '২. নামায কায়েম করা\n'
        '৩. যাকাত আদায় করা\n'
        '৪. রমযান মাসে রোযা রাখা\n'
        '৫. সামর্থ্য থাকলে বাইতুল্লাহর হজ্জ করা',
    source: 'সহীহ বুখারী ও সহীহ মুসলিম (ইবনু উমার রা. থেকে বর্ণিত হাদীস)',
  ),
  DiniItem(
    category: 'ঈমান ও ইসলাম',
    question: 'ঈমানের মৌলিক বিষয় কয়টি ও কী কী?',
    answer: 'ছয়টি: আল্লাহর প্রতি, তাঁর ফেরেশতাদের প্রতি, তাঁর কিতাবসমূহের প্রতি, '
        'তাঁর রাসূলগণের প্রতি, আখিরাত দিবসের প্রতি এবং ভালো-মন্দ তাকদীরের '
        'প্রতি ঈমান আনা।',
    source: 'সহীহ মুসলিম (জিবরীল (আ.)-এর প্রশ্নের হাদীস)',
  ),
  DiniItem(
    category: 'নামায',
    question: 'দৈনিক পাঁচ ওয়াক্ত নামাযের ফরজ রাকাত কয়টি?',
    answer: 'মুকিম (স্থায়ী বাসিন্দা) অবস্থায়: ফজর ২, যোহর ৪, আসর ৪, মাগরিব ৩, '
        'এশা ৪ রাকাত ফরজ। সফরে (মুসাফির অবস্থায়) চার রাকাতের নামায কসর '
        'হয়ে ২ রাকাত পড়া হয়।',
    source: 'সর্বসম্মত মৌলিক বিষয়; বিস্তারিত নিয়মের জন্য আলেমের কাছে জেনে নিন',
  ),
];

const String _askEmail = 'mahabubalom142@gmail.com';

class DiniJigyasaSection extends StatefulWidget {
  final void Function(String tab) setActiveTab;

  const DiniJigyasaSection({super.key, required this.setActiveTab});

  @override
  State<DiniJigyasaSection> createState() => _DiniJigyasaSectionState();
}

class _DiniJigyasaSectionState extends State<DiniJigyasaSection> {
  String _query = '';

  Future<void> _ask() async {
    try {
      await AndroidIntent(
        action: 'action_sendto',
        data: 'mailto:$_askEmail?subject=${Uri.encodeComponent('দ্বীনি জিজ্ঞাসা')}',
      ).launch();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ইমেইল খোলা যায়নি')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1F2937);
    final subColor = isDark ? Colors.white60 : Colors.grey[600];

    final items = diniItems.where((e) {
      if (_query.isEmpty) return true;
      return e.question.contains(_query) ||
          e.answer.contains(_query) ||
          e.category.contains(_query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back, color: textColor),
              onPressed: () => widget.setActiveTab('seba'),
            ),
            Text(
              'দ্বীনি জিজ্ঞাসা',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
        TextField(
          onChanged: (v) => setState(() => _query = v.trim()),
          decoration: InputDecoration(
            hintText: 'প্রশ্ন খুঁজুন',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: isDark ? const Color(0xFF0F172A) : Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.amber.withValues(alpha: 0.10)
                : const Color(0xFFFFF7E6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'এখানে শুধু মৌলিক বিষয় আছে। বিস্তারিত বা ব্যক্তিগত মাসআলার জন্য '
            'নির্ভরযোগ্য আলেমের কাছে জেনে নিন।',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: isDark ? Colors.amber[200] : const Color(0xFF7C5A12),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(30),
            child: Text(
              'কোনো প্রশ্ন পাওয়া যায়নি।',
              textAlign: TextAlign.center,
              style: TextStyle(color: subColor),
            ),
          )
        else
          for (final item in items)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(
                    item.question,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(item.category,
                      style: TextStyle(fontSize: 11, color: subColor)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  expandedAlignment: Alignment.centerLeft,
                  children: [
                    Text(
                      item.answer,
                      style: TextStyle(
                        color: isDark ? Colors.white70 : Colors.grey[800],
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'উৎস: ${item.source}',
                      style: TextStyle(fontSize: 11, color: subColor),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _ask,
          icon: const Icon(Icons.mail_outline, size: 18),
          label: const Text('আপনার প্রশ্ন পাঠান'),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
