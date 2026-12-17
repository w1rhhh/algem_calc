import "package:flutter/material.dart";

import "ui/screens/vector_screen.dart";
import "ui/screens/slae_screen.dart";
import "ui/screens/matrix_screen.dart";
import "ui/theme/app_theme.dart";
import "ui/widgets/floating_nav_bar.dart";

void main() {
  runApp(const AlgemCalcApp());
}

class AlgemCalcApp extends StatefulWidget {
  const AlgemCalcApp({super.key});

  @override
  State<AlgemCalcApp> createState() => _AlgemCalcAppState();
}

class _AlgemCalcAppState extends State<AlgemCalcApp> {
  late final ThemeData _lightTheme;
  late final ThemeData _darkTheme;
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    _lightTheme = AppTheme.light();
    _darkTheme = AppTheme.dark();
  }

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Algem Calc",
      debugShowCheckedModeBanner: false,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      themeMode: _themeMode,
      themeAnimationDuration: Duration.zero,
      home: _AppShell(
        isDark: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class _AppShell extends StatefulWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;

  const _AppShell({required this.isDark, required this.onToggleTheme});

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  int _tab = 0;

  static const _titles = ["Матрицы", "СЛАУ", "Векторы"];
  static const _items = [
    FloatingNavItem(icon: Icons.grid_view_rounded, label: "Матрицы"),
    FloatingNavItem(icon: Icons.functions_rounded, label: "СЛАУ"),
    FloatingNavItem(icon: Icons.north_east_rounded, label: "Векторы"),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(_titles[_tab]),
        ),
        actions: [
          IconButton(
            tooltip: "Сменить тему",
            onPressed: widget.onToggleTheme,
            icon: Icon(
              widget.isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: const [MatrixScreen(), SlaeScreen(), VectorScreen()],
      ),
      bottomNavigationBar: FloatingNavBar(
        currentIndex: _tab,
        items: _items,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}
