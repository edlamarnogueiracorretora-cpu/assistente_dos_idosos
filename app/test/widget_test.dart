import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:assistente_idosos/core/theme/app_theme.dart';
import 'package:assistente_idosos/core/widgets/app_widgets.dart';

void main() {
  group('AppButton', () {
    testWidgets('renders label and icon', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AppButton(
              label: 'Test Button',
              icon: Icons.check,
              onTap: () {},
            ),
          ),
        ),
      );
      expect(find.text('Test Button'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('shows loading indicator when loading=true', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AppButton(label: 'Loading', icon: Icons.check, onTap: null, loading: true),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading'), findsNothing);
    });
  });

  group('ErrorCard', () {
    testWidgets('displays message', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: ErrorCard(message: 'Erro de teste')),
        ),
      );
      expect(find.text('Erro de teste'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });
  });

  group('InitialsAvatar', () {
    testWidgets('shows correct initials for two names', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: InitialsAvatar(name: 'João Silva'))),
      );
      expect(find.text('JS'), findsOneWidget);
    });

    testWidgets('handles single name', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: InitialsAvatar(name: 'João'))),
      );
      expect(find.text('JO'), findsOneWidget);
    });
  });

  group('AppTheme', () {
    test('light theme uses Material 3', () {
      expect(AppTheme.light.useMaterial3, isTrue);
    });

    test('dark theme is dark', () {
      expect(AppTheme.dark.brightness, equals(Brightness.dark));
    });

    test('CardTheme is CardThemeData (not deprecated CardTheme)', () {
      expect(AppTheme.light.cardTheme, isA<CardThemeData>());
    });
  });
}
