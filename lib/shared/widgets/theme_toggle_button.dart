import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/theme/theme_cubit.dart';

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, mode) {
        final effectiveBrightness = mode == ThemeMode.system
            ? Theme.of(context).brightness
            : (mode == ThemeMode.dark ? Brightness.dark : Brightness.light);
        final isDark = effectiveBrightness == Brightness.dark;
        return IconButton(
          icon: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
          tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
          onPressed: () => context.read<ThemeCubit>().toggleTheme(),
        );
      },
    );
  }
}
