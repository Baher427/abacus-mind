import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_links.dart';
import '../../core/theme/brand_palette.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/soroban_logo.dart';

/// Localized reference guide explaining Soroban anatomy and complement rules.
class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.guideAndInfo)),
      body: AdaptivePageContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: kBrandNavy,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: kBrandGold.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const AbacusMindLogo(size: 72),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appTitle,
                          style: const TextStyle(
                            color: kBrandCream,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.appSubtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12.5,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: kBrandTeal.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: kBrandTeal.withValues(alpha: 0.48),
                            ),
                          ),
                          child: const Text(
                            'v${AppLinks.appVersion}',
                            style: TextStyle(
                              color: kBrandTeal,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.guideAboutTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.guideAboutBody,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: cs.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.guideSmallFriends,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _ComplementTable(
                      rows: [
                        ('+4', '+5 − 1', '−4', '−5 + 1'),
                        ('+3', '+5 − 2', '−3', '−5 + 2'),
                        ('+2', '+5 − 3', '−2', '−5 + 3'),
                        ('+1', '+5 − 4', '−1', '−5 + 4'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.guideBigFriends,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const _ComplementTable(
                      rows: [
                        ('+9', '+10 − 1', '−9', '−10 + 1'),
                        ('+8', '+10 − 2', '−8', '−10 + 2'),
                        ('+7', '+10 − 3', '−7', '−10 + 3'),
                        ('+6', '+10 − 4', '−6', '−10 + 4'),
                        ('+5', '+10 − 5', '−5', '−10 + 5'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(LucideIcons.lock, color: cs.primary, size: 20),
                title: Text(
                  l10n.guideOfflineTitle,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(l10n.guideOfflineBody),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComplementTable extends StatelessWidget {
  const _ComplementTable({required this.rows});

  final List<(String, String, String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Table(
        border: TableBorder.all(
          color: cs.outlineVariant.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(10),
        ),
        children: [
          TableRow(
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
            ),
            children: const [
              _Cell('+', bold: true),
              _Cell('Rule', bold: true),
              _Cell('−', bold: true),
              _Cell('Rule', bold: true),
            ],
          ),
          for (final r in rows)
            TableRow(
              children: [
                _Cell(r.$1, bold: true),
                _Cell(r.$2),
                _Cell(r.$3, bold: true),
                _Cell(r.$4),
              ],
            ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text, {this.bold = false});

  final String text;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
        ),
      ),
    );
  }
}
