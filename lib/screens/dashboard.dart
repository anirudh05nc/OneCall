import 'package:callone/app_styles/app_text_styles.dart';

import 'package:callone/widgets/hero_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_styles/app_colors.dart';
import '../widgets/select_concern_section.dart';

class Dashboard extends ConsumerStatefulWidget {
  const Dashboard({super.key});

  @override
  ConsumerState<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<Dashboard> {

  @override
  Widget build(BuildContext context) {
    final appColors = ref.watch(appColorsProvider);
    final textStyles = ref.watch(appTextStylesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroWidget(title: "Select Concern"),
        const Expanded(
          child: SelectConcernSection(),
        ),
      ],
    );
  }
}
