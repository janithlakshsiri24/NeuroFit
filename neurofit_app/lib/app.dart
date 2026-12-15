import 'package:flutter/material.dart';
import 'theme/neurofit_theme.dart';
import 'config/routes.dart';

class NeuroFitApp extends StatelessWidget {
  const NeuroFitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NeuroFit',
      debugShowCheckedModeBanner: false,
      theme: NeuroFitDesignTheme.dark,
      darkTheme: NeuroFitDesignTheme.dark,
      themeMode: ThemeMode.dark,
      initialRoute: AppRoutes.session,
      routes: AppRoutes.routes,
    );
  }
}
