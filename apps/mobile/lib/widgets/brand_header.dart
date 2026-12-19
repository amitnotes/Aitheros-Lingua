import 'package:flutter/material.dart';

import '../theme.dart';

/// Phone-width frame and brand header shared by the five tabs (design mockups).
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});

  static const double maxWidth = 430;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.onProfile});

  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: Brand.indigo, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: const Text('A', style: TextStyle(color: Brand.white, fontSize: 26, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('aitheros lingua',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Brand.indigo, fontWeight: FontWeight.w600)),
                const Text('Learn. Speak. Connect.', style: TextStyle(color: Brand.charcoal)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: onProfile,
            icon: const Icon(Icons.account_circle_outlined, color: Brand.indigo),
          ),
        ],
      ),
    );
  }
}

/// Course strip shown under the header. Only the French course exists (M1).
class CourseStrip extends StatelessWidget {
  const CourseStrip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: Brand.lavender, borderRadius: BorderRadius.circular(12)),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Master French',
                    style: TextStyle(fontWeight: FontWeight.w600, color: Brand.indigo, fontSize: 16)),
                SizedBox(height: 2),
                Text('Powered by Aitheros Lexica', style: TextStyle(color: Brand.charcoal, fontSize: 12)),
              ],
            ),
          ),
          Text('A1 · Beginner', style: TextStyle(color: Brand.charcoal)),
        ],
      ),
    );
  }
}
