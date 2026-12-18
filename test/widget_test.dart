
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:finance_tracker/main.dart';
import 'package:finance_tracker/config/supabase_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});

    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  });

  testWidgets('MONEY MATE login screen renders', (tester) async {
    await tester.pumpWidget(const MoneyMateApp());
    await tester.pump();

    expect(find.text('MONEY MATE'), findsOneWidget);
    expect(find.text('เข้าสู่ระบบ'), findsOneWidget);
    expect(
      find.text('ยังไม่มีบัญชี? สมัครสมาชิก'),
      findsOneWidget,
    );
  });

  testWidgets('User can switch to registration form', (tester) async {
    await tester.pumpWidget(const MoneyMateApp());
    await tester.pump();

    await tester.tap(find.text('ยังไม่มีบัญชี? สมัครสมาชิก'));
    await tester.pumpAndSettle();

    expect(find.text('สร้างบัญชีเพื่อเริ่มจัดการการเงิน'), findsOneWidget);
    expect(find.text('ชื่อที่ใช้แสดง'), findsOneWidget);
    expect(find.text('สมัครสมาชิก'), findsOneWidget);
  });
}
