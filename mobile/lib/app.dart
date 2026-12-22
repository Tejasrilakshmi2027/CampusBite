
import 'package:flutter/material.dart';

import 'core/router/app_router.dart';
import 'core/theme.dart';

class CampusBiteApp extends StatelessWidget {
  const CampusBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CampusBite',
      debugShowCheckedModeBanner: false,
      theme: CampusTheme.light,
      routerConfig: appRouter,
    );
  }
}
