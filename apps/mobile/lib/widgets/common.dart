import 'package:flutter/material.dart';

import '../theme.dart';

/// Visible on every screen: the content is a demo, not validated learning content.
class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Demo content. Not validated learning content.',
      child: Container(
        width: double.infinity,
        color: Brand.lavender,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: const Text(
          'DEMO · offline sample pack · not validated learning content',
          style: TextStyle(color: Brand.indigo, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// A label that says what a feature is in this build.
class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 12, color: Brand.indigo)),
      backgroundColor: Brand.white,
      side: const BorderSide(color: Brand.grey),
      visualDensity: VisualDensity.compact,
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Center(child: Text(message, textAlign: TextAlign.center)),
      );
}
