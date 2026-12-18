
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  runApp(const MoneyMateApp());
}

final supabase = Supabase.instance.client;

class MoneyMateApp extends StatelessWidget {
  const MoneyMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF176B50);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MONEY MATE',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          primary: green,
          surface: const Color(0xFFF8F9F5),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F9F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F9F5),
          foregroundColor: Color(0xFF183B2E),
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// ตรวจสอบสถานะการเข้าสู่ระบบ
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = supabase.auth.currentSession;

        if (session != null) {
          return const DashboardScreen();
        }

        return const LoginScreen();
      },
    );
  }
}

// --------------------------------------------------
// หน้าเข้าสู่ระบบและสมัครสมาชิก
// --------------------------------------------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final nameController = TextEditingController();

  bool isRegister = false;
  bool isLoading = false;
  bool hidePassword = true;

  Future<void> submit() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final name = nameController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showMessage('กรุณากรอกอีเมลและรหัสผ่าน');
      return;
    }

    if (isRegister && name.isEmpty) {
      showMessage('กรุณากรอกชื่อของคุณ');
      return;
    }

    if (password.length < 6) {
      showMessage('รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร');
      return;
    }

    setState(() => isLoading = true);

    try {
      if (isRegister) {
        final response = await supabase.auth.signUp(
          email: email,
          password: password,
          data: {'display_name': name},
        );

        if (response.session == null) {
          showMessage(
            'สมัครสมาชิกสำเร็จ กรุณาตรวจสอบอีเมลเพื่อยืนยันบัญชี',
          );
        } else {
          await createProfile(name);
          showMessage('สมัครสมาชิกสำเร็จ');
        }
      } else {
        final response = await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
        final profileName =
            response.user?.userMetadata?['display_name']?.toString() ??
            email.split('@').first;
        await createProfile(profileName);
      }
    } on AuthException catch (e) {
      showMessage(e.message);
    } catch (e) {
      showMessage('เกิดข้อผิดพลาด: $e');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> resetPassword() async {
    final email = emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      showMessage('กรุณากรอกอีเมลที่ถูกต้องก่อนขอรีเซ็ตรหัสผ่าน');
      return;
    }
    setState(() => isLoading = true);
    try {
      await supabase.auth.resetPasswordForEmail(email);
      showMessage('ส่งลิงก์รีเซ็ตรหัสผ่านไปยังอีเมลแล้ว');
    } on AuthException catch (e) {
      showMessage(e.message);
    } catch (e) {
      showMessage('ไม่สามารถส่งอีเมลได้: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> createProfile(String name) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    await supabase.from('profiles').upsert({
      'id': user.id,
      'display_name': name,
      'currency_code': 'THB',
    });
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  const SizedBox(height: 30),

                  Image.asset(
                    'photo/logo.png',
                    width: 110,
                    height: 110,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 90,
                      color: Color(0xFF176B50),
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Text(
                    'MONEY MATE',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: Color(0xFF176B50),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    isRegister
                        ? 'สร้างบัญชีเพื่อเริ่มจัดการการเงิน'
                        : 'จัดการเงินของคุณได้ง่ายขึ้น',
                    style: const TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 35),

                  if (isRegister) ...[
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'ชื่อที่ใช้แสดง',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 15),
                  ],

                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'อีเมล',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),

                  const SizedBox(height: 15),

                  TextField(
                    controller: passwordController,
                    obscureText: hidePassword,
                    decoration: InputDecoration(
                      labelText: 'รหัสผ่าน',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() => hidePassword = !hidePassword);
                        },
                        icon: Icon(
                          hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: isLoading ? null : submit,
                      child: isLoading
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                          : Text(
                              isRegister
                                  ? 'สมัครสมาชิก'
                                  : 'เข้าสู่ระบบ',
                            ),
                    ),
                  ),

                  if (!isRegister)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: isLoading ? null : resetPassword,
                        child: const Text('ลืมรหัสผ่าน?'),
                      ),
                    ),

                  const SizedBox(height: 8),

                  TextButton(
                    onPressed: () {
                      setState(() => isRegister = !isRegister);
                    },
                    child: Text(
                      isRegister
                          ? 'มีบัญชีอยู่แล้ว? เข้าสู่ระบบ'
                          : 'ยังไม่มีบัญชี? สมัครสมาชิก',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// หน้า Dashboard
// --------------------------------------------------

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool isLoading = true;
  List<Map<String, dynamic>> transactions = [];
  final searchController = TextEditingController();
  String selectedFilter = 'all';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get visibleTransactions {
    final query = searchController.text.trim().toLowerCase();
    return transactions.where((item) {
      final typeMatches = selectedFilter == 'all' || item['type'] == selectedFilter;
      final title = (item['title'] ?? '').toString().toLowerCase();
      final note = (item['note'] ?? '').toString().toLowerCase();
      return typeMatches && (query.isEmpty || title.contains(query) || note.contains(query));
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => isLoading = false);
      return;
    }

    try {
      final result = await supabase
          .from('transactions')
          .select()
          .eq('user_id', user.id)
          .order('transaction_date', ascending: false)
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        transactions = List<Map<String, dynamic>>.from(result);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('โหลดข้อมูลไม่สำเร็จ: $e')),
      );
    }
  }

  double get totalIncome {
    return transactions
        .where((item) => item['type'] == 'income')
        .fold(0.0, (sum, item) => sum + number(item['amount']));
  }

  double get totalExpense {
    return transactions
        .where((item) => item['type'] == 'expense')
        .fold(0.0, (sum, item) => sum + number(item['amount']));
  }

  double get balance => totalIncome - totalExpense;

  double number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  String money(double value) {
    return value.toStringAsFixed(2);
  }

  Future<void> addTransaction() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddTransactionScreen(),
      ),
    );

    if (result == true) {
      await loadTransactions();
    }
  }

  Future<void> editTransaction(Map<String, dynamic> transaction) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(transaction: transaction),
      ),
    );
    if (result == true) await loadTransactions();
  }

  Future<void> deleteTransaction(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบรายการ'),
        content: const Text('ต้องการลบรายการนี้ใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      await supabase
          .from('transactions')
          .delete()
          .eq('id', id)
          .eq('user_id', user.id);

      await loadTransactions();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ลบรายการไม่สำเร็จ: $e')),
      );
    }
  }

  Future<void> logout() async {
    await supabase.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'photo/logo.png',
              width: 36,
              height: 36,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.account_balance_wallet,
                color: Color(0xFF176B50),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'MONEY MATE',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'เมนูเพิ่มเติม',
            onSelected: (value) {
              if (value == 'budgets' || value == 'goals') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlanningScreen(isGoals: value == 'goals'),
                  ),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'budgets', child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.pie_chart_outline),
                title: Text('งบประมาณ'),
              )),
              PopupMenuItem(value: 'goals', child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.savings_outlined),
                title: Text('เป้าหมายการออม'),
              )),
            ],
          ),
          IconButton(
            tooltip: 'ออกจากระบบ',
            onPressed: logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: addTransaction,
        icon: const Icon(Icons.add),
        label: const Text('เพิ่มรายการ'),
      ),

      body: RefreshIndicator(
        onRefresh: loadTransactions,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'สวัสดี ${user?.userMetadata?['display_name'] ?? 'สมาชิก'}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'ภาพรวมการเงินของคุณ',
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 22),

            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF176B50),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ยอดเงินคงเหลือ',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '฿ ${money(balance)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'คำนวณจากรายรับหักรายจ่ายทั้งหมด',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: SummaryCard(
                    title: 'รายรับ',
                    amount: totalIncome,
                    icon: Icons.arrow_downward,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryCard(
                    title: 'รายจ่าย',
                    amount: totalExpense,
                    icon: Icons.arrow_upward,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'รายการทั้งหมด',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text('${transactions.length} รายการ',
                    style: const TextStyle(color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'ค้นหาชื่อรายการหรือหมายเหตุ',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'all', label: Text('ทั้งหมด')),
                ButtonSegment(value: 'income', label: Text('รายรับ')),
                ButtonSegment(value: 'expense', label: Text('รายจ่าย')),
              ],
              selected: {selectedFilter},
              onSelectionChanged: (value) => setState(() => selectedFilter = value.first),
            ),
            const SizedBox(height: 12),

            if (isLoading)
              const Center(child: CircularProgressIndicator())
            else if (visibleTransactions.isEmpty)
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 50,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 10),
                    Text('ยังไม่มีรายการบันทึก'),
                    Text(
                      'กดปุ่มเพิ่มรายการเพื่อเริ่มต้น',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              )
            else
              ...visibleTransactions.map((item) {
                final isIncome = item['type'] == 'income';
                final amount = number(item['amount']);
                final id = item['id'].toString();

                return Card(
                  color: Colors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isIncome
                          ? Colors.green.withValues(alpha: 0.12)
                          : Colors.red.withValues(alpha: 0.12),
                      child: Icon(
                        isIncome
                            ? Icons.south_west
                            : Icons.north_east,
                        color: isIncome ? Colors.green : Colors.red,
                      ),
                    ),
                    title: Text(
                      item['title']?.toString() ?? 'ไม่มีชื่อรายการ',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text([
                      item['transaction_date']?.toString() ?? '',
                      if ((item['note'] ?? '').toString().trim().isNotEmpty)
                        item['note'].toString(),
                    ].join(' • ')),
                    onTap: () => editTransaction(item),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${isIncome ? '+' : '-'}฿${money(amount)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isIncome ? Colors.green : Colors.red,
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              editTransaction(item);
                            } else if (value == 'delete') {
                              deleteTransaction(id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('แก้ไขรายการ'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('ลบรายการ'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 90),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// การ์ดสรุปรายรับและรายจ่าย
// --------------------------------------------------

class SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final IconData icon;
  final Color color;

  const SummaryCard({
    super.key,
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 5),
          Text(
            '฿ ${amount.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// หน้าเพิ่มรายรับและรายจ่าย
// --------------------------------------------------

class AddTransactionScreen extends StatefulWidget {
  final Map<String, dynamic>? transaction;

  const AddTransactionScreen({super.key, this.transaction});

  @override
  State<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState
    extends State<AddTransactionScreen> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final noteController = TextEditingController();

  String type = 'expense';
  DateTime selectedDate = DateTime.now();
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.transaction;
    if (item != null) {
      titleController.text = item['title']?.toString() ?? '';
      amountController.text = item['amount']?.toString() ?? '';
      noteController.text = item['note']?.toString() ?? '';
      type = item['type']?.toString() ?? 'expense';
      selectedDate = DateTime.tryParse(item['transaction_date']?.toString() ?? '') ?? DateTime.now();
    }
  }

  String dateText(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> chooseDate() async {
    final result = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (result != null) {
      setState(() => selectedDate = result);
    }
  }

  Future<void> saveTransaction() async {
    final title = titleController.text.trim();
    final amount = double.tryParse(amountController.text.trim());

    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กรุณากรอกชื่อรายการและจำนวนเงินให้ถูกต้อง'),
        ),
      );
      return;
    }

    final user = supabase.auth.currentUser;

    if (user == null) return;

    setState(() => isSaving = true);

    try {
      final payload = {
        'user_id': user.id,
        'title': title,
        'amount': amount,
        'type': type,
        'transaction_date': dateText(selectedDate),
        'note': noteController.text.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      if (widget.transaction == null) {
        await supabase.from('transactions').insert(payload);
      } else {
        await supabase
            .from('transactions')
            .update(payload)
            .eq('id', widget.transaction!['id'].toString())
            .eq('user_id', user.id);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.transaction == null ? 'บันทึกรายการสำเร็จ' : 'แก้ไขรายการสำเร็จ')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('บันทึกไม่สำเร็จ: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transaction == null ? 'เพิ่มรายการ' : 'แก้ไขรายการ'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'ประเภทของรายการ',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'income',
                label: Text('รายรับ'),
                icon: Icon(Icons.south_west),
              ),
              ButtonSegment(
                value: 'expense',
                label: Text('รายจ่าย'),
                icon: Icon(Icons.north_east),
              ),
            ],
            selected: {type},
            onSelectionChanged: (value) {
              setState(() => type = value.first);
            },
          ),

          const SizedBox(height: 25),

          const Text('ชื่อรายการ'),
          const SizedBox(height: 8),
          TextField(
            controller: titleController,
            decoration: const InputDecoration(
              hintText: 'เช่น เงินเดือน, ค่าอาหาร',
              prefixIcon: Icon(Icons.edit_outlined),
            ),
          ),

          const SizedBox(height: 18),

          const Text('จำนวนเงิน (บาท)'),
          const SizedBox(height: 8),
          TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            decoration: const InputDecoration(
              hintText: '0.00',
              prefixIcon: Icon(Icons.currency_exchange),
            ),
          ),

          const SizedBox(height: 18),

          const Text('วันที่'),
          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: chooseDate,
            icon: const Icon(Icons.calendar_month),
            label: Text(dateText(selectedDate)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.all(16),
            ),
          ),

          const SizedBox(height: 18),

          const Text('หมายเหตุ (ไม่บังคับ)'),
          const SizedBox(height: 8),
          TextField(
            controller: noteController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'รายละเอียดเพิ่มเติม...',
            ),
          ),

          const SizedBox(height: 30),

          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: isSaving ? null : saveTransaction,
              icon: const Icon(Icons.save_outlined),
              label: isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(widget.transaction == null ? 'บันทึกรายการ' : 'บันทึกการแก้ไข'),
            ),
          ),
        ],
      ),
    );
  }
}


// --------------------------------------------------
// หน้างบประมาณและเป้าหมายการออม
// --------------------------------------------------

class PlanningScreen extends StatefulWidget {
  final bool isGoals;
  const PlanningScreen({super.key, required this.isGoals});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  bool isLoading = true;
  bool isSaving = false;
  List<Map<String, dynamic>> items = [];

  String get table => widget.isGoals ? 'savings_goals' : 'budgets';
  String get pageTitle => widget.isGoals ? 'เป้าหมายการออม' : 'งบประมาณ';

  @override
  void initState() {
    super.initState();
    loadItems();
  }

  double amount(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

  Future<void> loadItems() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    try {
      final rows = await supabase.from(table).select().eq('user_id', user.id)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        items = List<Map<String, dynamic>>.from(rows);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('โหลด$pageTitleไม่สำเร็จ: $e')),
      );
    }
  }

  Future<void> showAddDialog() async {
    final name = TextEditingController();
    final target = TextEditingController();
    final current = TextEditingController(text: '0');
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(widget.isGoals ? 'สร้างเป้าหมายการออม' : 'ตั้งงบประมาณ'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'ชื่อ'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อ' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: target,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: widget.isGoals ? 'ยอดเงินเป้าหมาย (บาท)' : 'วงเงิน (บาท)',
                ),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim());
                  return n == null || n <= 0 ? 'กรุณากรอกจำนวนเงินมากกว่า 0' : null;
                },
              ),
              if (widget.isGoals) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: current,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'ออมแล้ว (บาท)'),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    final t = double.tryParse(target.text.trim()) ?? 0;
                    return n == null || n < 0 || n > t ? 'ยอดออมต้องอยู่ระหว่าง 0 ถึงยอดเป้าหมาย' : null;
                  },
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ยกเลิก')),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final user = supabase.auth.currentUser;
              if (user == null) return;
              Navigator.pop(dialogContext);
              setState(() => isSaving = true);
              try {
                final data = <String, dynamic>{
                  'user_id': user.id,
                  'name': name.text.trim(),
                  'updated_at': DateTime.now().toUtc().toIso8601String(),
                };
                if (widget.isGoals) {
                  data['target_amount'] = double.parse(target.text.trim());
                  data['current_amount'] = double.parse(current.text.trim());
                } else {
                  data['amount'] = double.parse(target.text.trim());
                  data['period'] = 'monthly';
                  data['start_date'] = DateTime(DateTime.now().year, DateTime.now().month, 1)
                      .toIso8601String().substring(0, 10);
                }
                await supabase.from(table).insert(data);
                await loadItems();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('บันทึก$pageTitleไม่สำเร็จ: $e')),
                  );
                }
              } finally {
                if (mounted) setState(() => isSaving = false);
              }
            },
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );
    name.dispose();
    target.dispose();
    current.dispose();
  }

  Future<void> addSavings(Map<String, dynamic> item) async {
    final controller = TextEditingController();
    final value = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('เพิ่มเงินออม • ${item['name']}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'จำนวนเงินที่ออมเพิ่ม (บาท)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('ยกเลิก')),
          FilledButton(
            onPressed: () {
              final n = double.tryParse(controller.text.trim());
              if (n == null || n <= 0) return;
              Navigator.pop(dialogContext, n);
            },
            child: const Text('เพิ่มเงินออม'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    try {
      final updated = amount(item['current_amount']) + value;
      await supabase.from('savings_goals').update({
        'current_amount': updated,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', item['id'].toString()).eq('user_id', supabase.auth.currentUser!.id);
      await loadItems();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เพิ่มเงินออมไม่สำเร็จ: $e')),
        );
      }
    }
  }

  Future<void> deleteItem(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('ลบ$pageTitle'),
        content: const Text('ยืนยันการลบรายการนี้หรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ยกเลิก')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ลบ')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await supabase.from(table).delete().eq('id', id)
          .eq('user_id', supabase.auth.currentUser!.id);
      await loadItems();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ลบไม่สำเร็จ: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(pageTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isSaving ? null : showAddDialog,
        icon: const Icon(Icons.add),
        label: Text(widget.isGoals ? 'สร้างเป้าหมาย' : 'ตั้งงบประมาณ'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.isGoals ? Icons.savings_outlined : Icons.pie_chart_outline,
                            size: 56, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text('ยังไม่มี$pageTitle'),
                        const SizedBox(height: 6),
                        const Text('กดปุ่มด้านล่างเพื่อเริ่มต้น', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadItems,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final target = amount(widget.isGoals ? item['target_amount'] : item['amount']);
                      final saved = amount(item['current_amount']);
                      final progress = widget.isGoals && target > 0
                          ? (saved / target).clamp(0.0, 1.0).toDouble()
                          : 0.0;
                      return Card(
                        elevation: 0,
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text('${item['name']}',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (_) => deleteItem(item['id'].toString()),
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'delete', child: Text('ลบ')),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(widget.isGoals
                                  ? 'ออมแล้ว ฿${saved.toStringAsFixed(2)} จาก ฿${target.toStringAsFixed(2)}'
                                  : 'วงเงินต่อเดือน ฿${target.toStringAsFixed(2)}'),
                              if (widget.isGoals) ...[
                                const SizedBox(height: 10),
                                LinearProgressIndicator(value: progress, minHeight: 8),
                                const SizedBox(height: 6),
                                Text('${(progress * 100).toStringAsFixed(0)}% ของเป้าหมาย',
                                    style: const TextStyle(color: Colors.grey)),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: saved >= target ? null : () => addSavings(item),
                                    icon: const Icon(Icons.add),
                                    label: const Text('เพิ่มเงินออม'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
