import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';

class SupportSection extends StatelessWidget {
  final void Function(String tab) setActiveTab;

  const SupportSection({super.key, required this.setActiveTab});

  static const String _email = 'mahabubalom142@gmail.com';
  static const String _phone = '+393509012343';
  static const String _whatsapp = '393509012343';

  Future<void> _launch(BuildContext context, String action, String data) async {
    try {
      await AndroidIntent(action: action, data: data).launch();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('খোলা যায়নি')),
      );
    }
  }

  Widget _contactButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        ),
      ),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : const Color(0xFF1F2937),
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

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
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            'সমস্যার সমাধান না হলে যোগাযোগ করুন',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white70 : Colors.grey[700],
              fontSize: 13,
            ),
          ),
        ),
        _contactButton(
          context: context,
          isDark: isDark,
          icon: Icons.mail_outline,
          label: 'ইমেইল করুন',
          color: const Color(0xFF1565C0),
          onTap: () => _launch(
            context,
            'action_sendto',
            'mailto:$_email?subject=${Uri.encodeComponent('Nur Islamic App')}',
          ),
        ),
        _contactButton(
          context: context,
          isDark: isDark,
          icon: Icons.chat_outlined,
          label: 'WhatsApp-এ মেসেজ করুন',
          color: const Color(0xFF2E7D32),
          onTap: () =>
              _launch(context, 'action_view', 'https://wa.me/$_whatsapp'),
        ),
        _contactButton(
          context: context,
          isDark: isDark,
          icon: Icons.call_outlined,
          label: 'ফোন করুন',
          color: const Color(0xFF00897B),
          onTap: () => _launch(context, 'action_dial', 'tel:$_phone'),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
