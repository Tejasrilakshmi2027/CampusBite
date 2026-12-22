import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campusbite/main.dart';

void main() {
  testWidgets('CampusBite sign-in screen renders', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AuthPage(onSuccess: _noop)));
    await tester.pump();
    expect(find.text('Good food. Smarter campus.'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('New here? Create an account'), findsOneWidget);
  });
}

void _noop() {}
