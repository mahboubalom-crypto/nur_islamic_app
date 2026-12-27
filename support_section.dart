import 'package:flutter/material.dart';

class SupportSection extends StatelessWidget {
  final void Function(String tab) setActiveTab;

  const SupportSection({super.key, required this.setActiveTab});

  static const List<Map<String, String>> _faqs = [
    {
      'q': 'আজান বাজছে না',
      'a': 'ফোনের Settings → Apps → এই অ্যাপ-এ গিয়ে এগুলো দেখুন:\n'
          '• Notifications চালু আছে কিনা\n'
          '• Alarms & reminders (বা Special app access) চালু আছে কিনা\n'
          '• Battery → Unrestricted (সীমাহীন) করা আছে কিনা\n'
          '• কিছু ফোনে (Oppo, Xiaomi, Vivo ইত্যাদি) Autostart চালু করুন\n\n'
          'ফোন সাইলেন্ট থাকলে অ্যালার্মের ভলিউম শূন্য নয় কিনা আর '
          'Do Not Disturb-এ অ্যালার্ম বন্ধ নেই কিনা দেখুন।',
    },
    {
      'q': 'নামাযের সময় ঠিক মিলছে না',
      'a': 'প্রথমে ওপরের শহরের নামে চেপে আপনার সঠিক অবস্থান বেছে নিন। '
          'তারপর প্রোফাইল → নামাযের সেটিংস থেকে সময় গণনার পদ্ধতি আপনার '
          'এলাকার মসজিদের সাথে মিলিয়ে বেছে নিন।',
    },
    {
      'q': 'অবস্থান কীভাবে বদলাব?',
      'a': 'ওপরে শহরের নামে চাপুন। সেখানে GPS দিয়ে বর্তমান অবস্থান নির্ণয়, '
          'অথবা দেশ ও শহর খুঁজে বেছে নেওয়া যায়।',
    },
    {
      'q': 'থিম (ডার্ক/লাইট) কীভাবে বদলাব?',
      'a': 'বিবিধ → সেটিংস ও অন্যান্য → থিম। সেখানে অটো, সিস্টেম, লাইট ও '
          'ডার্ক বেছে নেওয়া যায়, সাথে রঙও।',
    },
    {
      'q': 'বুকমার্ক হারাবে না তো?',
      'a': 'বুকমার্ক শুধু এই ফোনে থাকে। অ্যাপ মুছে ফেললে বা ফোন বদলালে '
          'হারিয়ে যায়। প্রোফাইল → বুকমার্ক → "ব্যাকআপ / রিস্টোর করুন" থেকে '
          'ব্যাকআপের লেখা কপি করে কোথাও রেখে দিন, পরে ফিরিয়ে আনতে পারবেন।',
    },
    {
      'q': 'আমার তথ্য কোথায় থাকে?',
      'a': 'নাম, মোবাইল, ইমেইল, বুকমার্ক ও ফিডব্যাক শুধু এই ফোনেই সেভ থাকে, '
          'কোথাও পাঠানো হয় না। প্রোফাইল → লগ আউট করলে নাম, মোবাইল ও ইমেইল '
          'মুছে যায়।',
    },
    {
      'q': 'ডাউনলোড করা বয়ান কোথায় দেখব?',
      'a': 'প্রোফাইল → ডাউনলোডকৃত বয়ান। নতুন ডাউনলোড করতে বয়ানের তালিকায় '
          'প্রতিটির পাশের ডাউনলোড চিহ্নে চাপুন।',
    },
  ];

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
              onPressed: () => setActiveTab('seba'),
            ),
            Text(
              'সাপোর্ট',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'সাধারণ প্রশ্ন ও সমাধান',
            style: TextStyle(
              color: isDark ? Colors.white60 : Colors.grey[600],
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (final faq in _faqs)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: Text(
                  faq['q']!,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedAlignment: Alignment.centerLeft,
                children: [
                  Text(
                    faq['a']!,
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.grey[800],
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
