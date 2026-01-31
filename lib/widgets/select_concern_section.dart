import 'package:callone/app_styles/app_colors.dart';
import 'package:callone/app_styles/app_text_styles.dart';
import 'package:callone/providers/concern_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/concern.dart';
import 'concern_card.dart';

class SelectConcernSection extends ConsumerWidget {
  const SelectConcernSection({super.key});

  Widget build(BuildContext context, WidgetRef ref) {
    final selectedConcernId = ref.watch(concernProvider);
    final appColors = ref.watch(appColorsProvider);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(left: 16, top: 10, bottom: 10),
            child: Text(
              "Top Concerns",
              style: TextStyle(fontWeight: FontWeight.w600, color: appColors.text),
            ),
          ),
        ),

        SliverPadding(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 50),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 20,
              crossAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
                  (context, index) {
                final concern = concerns[index];
                return ConcernCard(
                  concern: concern,
                  isSelected: concern.id == selectedConcernId,
                  onTap: () {
                    ref.read(concernProvider.notifier).selectConcern(concern.id);
                  },
                );
              },
              childCount: concerns.length,
            ),
          ),
        ),
      ],
    );
  }
}
