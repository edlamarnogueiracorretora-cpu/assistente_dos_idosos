import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:assistente_idosos/core/theme/app_theme.dart';
import 'package:assistente_idosos/core/theme/app_colors.dart';
import 'package:assistente_idosos/core/widgets/app_widgets.dart';
import 'package:assistente_idosos/domain/entities/entities.dart';

void main() {
  group('AppButton', () {
    testWidgets('renders label and icon', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: AppButton(label: 'Test', icon: Icons.check, onTap: () {})),
      ));
      expect(find.text('Test'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('shows loading indicator when loading=true', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: AppButton(label: 'Loading', icon: Icons.check, onTap: null, loading: true)),
      ));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('ErrorCard', () {
    testWidgets('displays message', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: ErrorCard(message: 'Erro de teste')),
      ));
      expect(find.text('Erro de teste'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });
  });

  group('InitialsAvatar', () {
    testWidgets('shows correct initials for two names', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: InitialsAvatar(name: 'João Silva'))));
      expect(find.text('JS'), findsOneWidget);
    });

    testWidgets('handles single name', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: InitialsAvatar(name: 'João'))));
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

    test('CardTheme is CardThemeData', () {
      expect(AppTheme.light.cardTheme, isA<CardThemeData>());
    });
  });

  group('AppColors', () {
    test('catMedicine exists (was purple)', () {
      expect(AppColors.catMedicine, isA<Color>());
    });

    test('catWater exists (was waterBlue)', () {
      expect(AppColors.catWater, isA<Color>());
    });
  });

  group('ChatMessage entity', () {
    test('createdAt defaults to DateTime.now()', () {
      final before = DateTime.now();
      final msg = ChatMessage(elderlyId: 'id', role: 'user', content: 'Olá');
      final after = DateTime.now();
      expect(msg.createdAt.isAfter(before) || msg.createdAt.isAtSameMomentAs(before), isTrue);
      expect(msg.createdAt.isBefore(after) || msg.createdAt.isAtSameMomentAs(after), isTrue);
    });

    test('isAI returns true for assistant role', () {
      final msg = ChatMessage(elderlyId: 'id', role: 'assistant', content: 'Olá');
      expect(msg.isAI, isTrue);
    });
  });

  group('WaterLog entity', () {
    test('goalReached when cups >= goalCups', () {
      final log = WaterLog(elderlyId: 'id', cups: 8, goalCups: 8, date: DateTime.now());
      expect(log.goalReached, isTrue);
    });

    test('progress returns correct fraction', () {
      final log = WaterLog(elderlyId: 'id', cups: 4, goalCups: 8, date: DateTime.now());
      expect(log.progress, 0.5);
    });
  });
}
