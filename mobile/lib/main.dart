import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';

const apiBase = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://127.0.0.1:8000/api/v1');
const orange = Color(0xFFFF7139);
const cream = Color(0xFFFFF8F1);
const ink = Color(0xFF29231F);
const muted = Color(0xFF81766F);
const green = Color(0xFF287B58);

void main() => runApp(const CampusBiteApp());

class Api {
  static const storage = FlutterSecureStorage();
  static final Dio dio = Dio(BaseOptions(
    baseUrl: apiBase,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 25),
    headers: {'Content-Type': 'application/json'},
  ))..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
    final token = await storage.read(key: 'token');
    if (token != null && token.isNotEmpty) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }));

  static Future<dynamic> get(String path) async => (await dio.get(path)).data;
  static Future<dynamic> post(String path, Map<String, dynamic> body) async => (await dio.post(path, data: body)).data;
  static Future<dynamic> patch(String path, Map<String, dynamic> body) async => (await dio.patch(path, data: body)).data;
  static Future<dynamic> delete(String path) async => (await dio.delete(path)).data;

  static String message(Object error) {
    if (error is DioException) {
      final body = error.response?.data;
      if (body is Map && body['detail'] != null) {
        final detail = body['detail'];
        if (detail is List) return detail.map((e) => e is Map ? (e['msg'] ?? e).toString() : e.toString()).join('\n');
        return detail.toString();
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'Cannot reach CampusBite server. Keep the backend running and check API_BASE_URL.';
      }
      return error.message ?? 'Request failed. Please try again.';
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}

class CampusBiteApp extends StatelessWidget {
  const CampusBiteApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CampusBite', debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(seedColor: orange, primary: orange, surface: cream),
      textTheme: GoogleFonts.manropeTextTheme(),
      appBarTheme: const AppBarTheme(backgroundColor: cream, foregroundColor: ink, elevation: 0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFEDE4DC))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: orange, width: 1.5)),
      ),
    ),
    home: const Gate(),
  );
}

class Gate extends StatefulWidget { const Gate({super.key}); @override State<Gate> createState() => _GateState(); }
class _GateState extends State<Gate> {
  bool loading = true;
  @override void initState() { super.initState(); _check(); }
  Future<void> _check() async { final token = await Api.storage.read(key: 'token'); if (mounted) setState(() => loading = false); if (token != null && mounted) _openShell(); }
  void _openShell() { Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Shell())); }
  @override Widget build(BuildContext context) => loading ? const Scaffold(body: Center(child: CircularProgressIndicator(color: orange))) : AuthPage(onSuccess: _openShell);
}

class AuthPage extends StatefulWidget {
  final VoidCallback onSuccess;
  const AuthPage({super.key, required this.onSuccess});
  @override State<AuthPage> createState() => _AuthPageState();
}
class _AuthPageState extends State<AuthPage> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final campus = TextEditingController(text: 'SVECW');
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false, restaurant = false, busy = false, obscure = true;
  String error = '';

  @override void dispose() { name.dispose(); campus.dispose(); email.dispose(); password.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    setState(() { busy = true; error = ''; });
    try {
      if (register) {
        await Api.post('/auth/register', {
          'name': name.text.trim(), 'email': email.text.trim(), 'password': password.text,
          'role': restaurant ? 'restaurant' : 'student', 'campus_id': campus.text.trim(),
        });
      }
      final result = await Api.post('/auth/login', {'email': email.text.trim(), 'password': password.text});
      await Api.storage.write(key: 'token', value: result['access_token'].toString());
      if (mounted) widget.onSuccess();
    } catch (e) { if (mounted) setState(() => error = Api.message(e)); }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Form(
        key: formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 62, height: 62, decoration: BoxDecoration(color: orange, borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.ramen_dining, color: Colors.white, size: 32)),
          const SizedBox(height: 26),
          Text(register ? 'Join your campus food community' : 'Good food. Smarter campus.', style: const TextStyle(fontSize: 29, height: 1.15, fontWeight: FontWeight.w900, color: ink)),
          const SizedBox(height: 10), const Text('Predict demand. Discover affordable meals. Help reduce food waste.', style: TextStyle(color: muted, height: 1.5)),
          const SizedBox(height: 28),
          if (register) ...[
            _input(name, 'Full name', validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your name' : null),
            _input(campus, 'College / Campus ID', validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your campus ID' : null),
          ],
          _input(email, 'Email address', type: TextInputType.emailAddress, validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null),
          TextFormField(controller: password, obscureText: obscure, validator: (v) => (v == null || v.length < 8) ? 'Password must be at least 8 characters' : null,
            decoration: InputDecoration(labelText: 'Password', suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility : Icons.visibility_off)))),
          if (register) SwitchListTile(contentPadding: EdgeInsets.zero, value: restaurant, onChanged: (v) => setState(() => restaurant = v), title: const Text('I represent a campus restaurant')),
          if (error.isNotEmpty) Container(width: double.infinity, margin: const EdgeInsets.only(top: 16), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.red.withValues(alpha: .08), borderRadius: BorderRadius.circular(12)), child: Text(error, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, height: 54, child: FilledButton(onPressed: busy ? null : submit, style: FilledButton.styleFrom(backgroundColor: orange, foregroundColor: Colors.white), child: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(register ? 'Create account' : 'Sign in', style: const TextStyle(fontWeight: FontWeight.bold)))),
          Center(child: TextButton(onPressed: busy ? null : () => setState(() { register = !register; error = ''; }), child: Text(register ? 'Already registered? Sign in' : 'New here? Create an account'))),
        ]),
      )),
    ))),
  );
}

Widget _input(TextEditingController controller, String label, {TextInputType type = TextInputType.text, String? Function(String?)? validator}) => Padding(
  padding: const EdgeInsets.only(bottom: 14), child: TextFormField(controller: controller, keyboardType: type, validator: validator, decoration: InputDecoration(labelText: label)));

class Shell extends StatefulWidget { const Shell({super.key}); @override State<Shell> createState() => _ShellState(); }
class _ShellState extends State<Shell> {
  Map<String, dynamic> profile = {}; bool loading = true; int index = 0;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try { final data = await Api.get('/auth/me'); profile = Map<String, dynamic>.from(data); }
    catch (_) { await Api.storage.delete(key: 'token'); }
    if (mounted) setState(() => loading = false);
  }
  Future<void> _logout() async { await Api.storage.delete(key: 'token'); if (!mounted) return; Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Gate()), (_) => false); }

  @override Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: orange)));
    if (profile.isEmpty) return Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('Session expired. Please sign in.'), FilledButton(onPressed: _logout, child: const Text('Sign in'))])));
    final role = profile['role']?.toString() ?? 'student';
    final List<Widget> pages;
    final List<String> labels;
    final List<IconData> icons;
    if (role == 'restaurant') {
      pages = [RestaurantHome(profile: profile), const RestaurantOffersPage(), const RestaurantBookingsPage()];
      labels = ['Overview', 'Offers', 'Bookings']; icons = [Icons.dashboard_outlined, Icons.local_offer_outlined, Icons.receipt_long];
    } else if (role == 'admin') {
      pages = [const AdminHome(), const AdminRestaurantsPage()]; labels = ['Overview', 'Approvals']; icons = [Icons.dashboard_outlined, Icons.verified_user_outlined];
    } else {
      pages = [StudentHome(profile: profile), const IntentionsPage(), const OffersPage(), const ReservationsPage()];
      labels = ['Home', 'My plans', 'Offers', 'Bookings']; icons = [Icons.home_outlined, Icons.calendar_month, Icons.local_offer_outlined, Icons.receipt_long];
    }
    if (index >= pages.length) index = 0;
    return Scaffold(
      appBar: AppBar(title: Row(children: [const Icon(Icons.ramen_dining, color: orange), const SizedBox(width: 8), const Text('CampusBite', style: TextStyle(fontWeight: FontWeight.w900, color: ink))]), actions: [Padding(padding: const EdgeInsets.only(right: 12), child: IconButton(tooltip: 'Sign out', onPressed: _logout, icon: const Icon(Icons.logout)))]),
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: (v) => setState(() => index = v), destinations: List.generate(labels.length, (i) => NavigationDestination(icon: Icon(icons[i]), label: labels[i]))),
    );
  }
}

class StudentHome extends StatelessWidget {
  final Map<String, dynamic> profile;
  const StudentHome({super.key, required this.profile});
  @override Widget build(BuildContext context) {
    final name = profile['name']?.toString().split(' ').first ?? 'Student';
    final campus = profile['campus_id']?.toString() ?? 'Your campus';
    return ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 28), children: [
      Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(gradient: const LinearGradient(colors: [ink, Color(0xFF514039)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(24)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('YOUR CAMPUS. YOUR FOOD.', style: TextStyle(color: Color(0xFFFFB08D), fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        const SizedBox(height: 12), Text('Hey, $name 👋', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
        const SizedBox(height: 5), Text(campus, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 18), const Text('Tell campus kitchens what you may want. Find better-value meals when offers go live.', style: TextStyle(color: Colors.white, height: 1.5)),
      ])),
      const SizedBox(height: 22), const SectionHeading('What are you hungry for?', 'A little signal helps kitchens plan smarter.'),
      ActionCard(icon: Icons.add_circle_outline, title: 'Share a meal intention', subtitle: 'Plan a meal you may want — no order or payment.', onTap: () async { final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const IntentionForm())); if (saved == true && context.mounted) { Navigator.push(context, MaterialPageRoute(builder: (_) => const IntentionsPage())); } }),
      ActionCard(icon: Icons.local_offer_outlined, title: 'Explore campus offers', subtitle: 'Browse affordable meals from approved kitchens.', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OffersPage()))),
      ActionCard(icon: Icons.receipt_long, title: 'My reservations', subtitle: 'See meals you have actually reserved.', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReservationsPage()))),
      const SizedBox(height: 12), const PrivacyBanner(),
    ]);
  }
}

class SectionHeading extends StatelessWidget {
  final String title, subtitle;
  const SectionHeading(this.title, this.subtitle, {super.key});
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: ink)), const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: muted))]));
}
class ActionCard extends StatelessWidget {
  final IconData icon; final String title, subtitle; final VoidCallback onTap;
  const ActionCard({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});
  @override Widget build(BuildContext context) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFF0E7DF))), child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), leading: CircleAvatar(backgroundColor: orange.withValues(alpha: .12), child: Icon(icon, color: orange)), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: ink)), subtitle: Text(subtitle, style: const TextStyle(color: muted)), trailing: const Icon(Icons.chevron_right), onTap: onTap));
}
class PrivacyBanner extends StatelessWidget {
  const PrivacyBanner({super.key});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: green.withValues(alpha: .09), borderRadius: BorderRadius.circular(16)), child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.shield_outlined, color: green), SizedBox(width: 10), Expanded(child: Text('Privacy first: restaurants see aggregated demand only when at least five distinct students contribute.', style: TextStyle(color: green, height: 1.4, fontWeight: FontWeight.w600)))]));
}

class IntentionForm extends StatefulWidget { const IntentionForm({super.key}); @override State<IntentionForm> createState() => _IntentionFormState(); }
class _IntentionFormState extends State<IntentionForm> {
  final formKey = GlobalKey<FormState>(); final min = TextEditingController(text: '40'); final max = TextEditingController(text: '100');
  DateTime date = DateTime.now().add(const Duration(days: 1)); String slot = 'lunch', category = 'south_indian', diet = 'vegetarian'; bool busy = false; String error = '';
  @override void dispose() { min.dispose(); max.dispose(); super.dispose(); }
  Future<void> save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    final minValue = int.tryParse(min.text) ?? 0, maxValue = int.tryParse(max.text) ?? 0;
    if (minValue > maxValue) { setState(() => error = 'Minimum budget cannot exceed maximum budget.'); return; }
    setState(() { busy = true; error = ''; });
    try {
      await Api.post('/intentions', {'meal_date': '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}', 'meal_slot': slot, 'category': category, 'dietary_preference': diet, 'min_budget': minValue, 'max_budget': maxValue});
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Meal intention saved. You can view it under My plans.'))); Navigator.pop(context, true); }
    } catch (e) { if (mounted) setState(() => error = Api.message(e)); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Share meal intention')), body: Form(key: formKey, child: ListView(padding: const EdgeInsets.all(20), children: [
    const Text('Help your campus kitchens understand demand. This is an expression of interest, not an order.', style: TextStyle(color: muted, height: 1.5)), const SizedBox(height: 20),
    ListTile(tileColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), title: const Text('Meal date'), subtitle: Text('${date.day}/${date.month}/${date.year}'), trailing: const Icon(Icons.calendar_month, color: orange), onTap: () async { final selected = await showDatePicker(context: context, initialDate: date, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 31))); if (selected != null) setState(() => date = selected); }),
    const SizedBox(height: 14), _dropdown('Meal slot', slot, const {'breakfast': 'Breakfast', 'lunch': 'Lunch', 'evening_snack': 'Evening snack', 'dinner': 'Dinner'}, (v) => setState(() => slot = v)),
    _dropdown('Food category', category, const {'south_indian': 'South Indian', 'north_indian': 'North Indian', 'biryani': 'Biryani', 'chinese': 'Chinese', 'fast_food': 'Fast food', 'healthy': 'Healthy', 'snacks': 'Snacks', 'other': 'Other'}, (v) => setState(() => category = v)),
    _dropdown('Dietary preference', diet, const {'vegetarian': 'Vegetarian', 'non_vegetarian': 'Non-vegetarian', 'vegan': 'Vegan', 'eggetarian': 'Eggetarian', 'no_preference': 'No preference'}, (v) => setState(() => diet = v)),
    Row(children: [Expanded(child: _budgetField(min, 'Min budget (₹)')), const SizedBox(width: 12), Expanded(child: _budgetField(max, 'Max budget (₹)'))]),
    if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error, style: const TextStyle(color: Colors.red))),
    const SizedBox(height: 20), SizedBox(height: 52, child: FilledButton(onPressed: busy ? null : save, child: busy ? const CircularProgressIndicator(color: Colors.white) : const Text('Save meal intention'))),
  ])));
}
Widget _budgetField(TextEditingController controller, String label) => TextFormField(controller: controller, keyboardType: TextInputType.number, validator: (v) { final n = int.tryParse(v ?? ''); if (n == null || n < 20 || n > 2000) return '₹20–₹2,000'; return null; }, decoration: InputDecoration(labelText: label));
Widget _dropdown(String label, String value, Map<String, String> options, ValueChanged<String> onChanged) => Padding(padding: const EdgeInsets.only(bottom: 13), child: DropdownButtonFormField<String>(initialValue: value, decoration: InputDecoration(labelText: label), items: options.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(), onChanged: (v) { if (v != null) onChanged(v); }));

class IntentionsPage extends StatefulWidget { const IntentionsPage({super.key}); @override State<IntentionsPage> createState() => _IntentionsPageState(); }
class _IntentionsPageState extends State<IntentionsPage> {
  late Future<dynamic> future;
  @override void initState() { super.initState(); future = Api.get('/intentions/mine'); }
  void refresh() => setState(() => future = Api.get('/intentions/mine'));
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: cream,
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: orange, foregroundColor: Colors.white,
      onPressed: () async { final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const IntentionForm())); if (saved == true) refresh(); },
      icon: const Icon(Icons.add), label: const Text('Add intention'),
    ),
    body: RefreshIndicator(onRefresh: () async { refresh(); await future; }, child: FutureBuilder<dynamic>(future: future, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: orange));
    if (snapshot.hasError) return ErrorState(message: Api.message(snapshot.error!), onRetry: refresh);
    final rows = (snapshot.data as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    return ListView(padding: const EdgeInsets.all(18), children: [
      Row(children: [const Expanded(child: SectionHeading('My meal plans', 'Intentions are not confirmed orders.')), IconButton(onPressed: refresh, icon: const Icon(Icons.refresh))]),
      if (rows.isEmpty) const EmptyState(icon: Icons.event_note, title: 'No meal intentions yet', subtitle: 'Share what you may want to eat. Your plans will appear here.'),
      ...rows.map((item) => IntentionCard(item: item, onCancel: () async { try { await Api.delete('/intentions/${item['id']}'); refresh(); } catch (e) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(Api.message(e)))); } })),
    ]);
  })));
}
class IntentionCard extends StatelessWidget {
  final Map<String, dynamic> item; final VoidCallback onCancel;
  const IntentionCard({super.key, required this.item, required this.onCancel});
  @override Widget build(BuildContext context) {
    final status = item['status']?.toString() ?? 'active';
    return Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFF0E7DF))), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(_pretty(item['category']), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: ink))), StatusPill(status: status)]),
      const SizedBox(height: 10), Text('${_pretty(item['meal_slot'])}  •  ${item['meal_date'] ?? ''}', style: const TextStyle(color: muted)),
      const SizedBox(height: 6), Text('${item['dietary_preference'] ?? 'No preference'}  •  ₹${item['min_budget']}–₹${item['max_budget']}', style: const TextStyle(fontWeight: FontWeight.w700)),
      if (status == 'active') Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: onCancel, icon: const Icon(Icons.close, size: 16), label: const Text('Cancel intention'))),
    ])));
  }
}

class OffersPage extends StatefulWidget { const OffersPage({super.key}); @override State<OffersPage> createState() => _OffersPageState(); }
class _OffersPageState extends State<OffersPage> {
  late Future<dynamic> future;
  @override void initState() { super.initState(); future = Api.get('/offers'); }
  void refresh() => setState(() => future = Api.get('/offers'));
  Future<void> reserve(Map<String, dynamic> offer) async {
    try { await Api.post('/reservations', {'offer_id': offer['id'], 'quantity': 1}); if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Meal reserved successfully. View it in Bookings.'))); refresh(); } }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(Api.message(e)))); }
  }
  @override Widget build(BuildContext context) => FutureBuilder<dynamic>(future: future, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: orange));
    if (snapshot.hasError) return ErrorState(message: Api.message(snapshot.error!), onRetry: refresh);
    final rows = (snapshot.data as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    return RefreshIndicator(onRefresh: () async { refresh(); await future; }, child: ListView(padding: const EdgeInsets.all(18), children: [
      Row(children: [const Expanded(child: SectionHeading('Campus offers', 'Affordable meals from approved kitchens.')), IconButton(onPressed: refresh, icon: const Icon(Icons.refresh))]),
      if (rows.isEmpty) const EmptyState(icon: Icons.local_offer_outlined, title: 'No offers available yet', subtitle: 'Approved campus restaurants will publish offers here.'),
      ...rows.map((offer) => OfferCard(offer: offer, onReserve: () => reserve(offer))),
    ]));
  });
}
class OfferCard extends StatelessWidget {
  final Map<String, dynamic> offer; final VoidCallback onReserve; final bool canReserve;
  const OfferCard({super.key, required this.offer, required this.onReserve, this.canReserve = true});
  @override Widget build(BuildContext context) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFF0E7DF))), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [const CircleAvatar(backgroundColor: Color(0xFFFFE9DF), child: Icon(Icons.restaurant, color: orange)), const SizedBox(width: 10), Expanded(child: Text(offer['title']?.toString() ?? 'Campus meal', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: ink)))]),
    if ((offer['description'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(offer['description'].toString(), style: const TextStyle(color: muted))),
    const SizedBox(height: 12), Row(children: [Text('₹${offer['price'] ?? '--'}', style: const TextStyle(fontSize: 22, color: green, fontWeight: FontWeight.w900)), if (offer['original_price'] != null) Padding(padding: const EdgeInsets.only(left: 8), child: Text('₹${offer['original_price']}', style: const TextStyle(color: muted, decoration: TextDecoration.lineThrough))), const Spacer(), Text('${offer['remaining_quantity'] ?? 0} left', style: const TextStyle(color: muted))]),
    const SizedBox(height: 12), SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: canReserve && (offer['remaining_quantity'] ?? 0) > 0 ? onReserve : null, icon: Icon(canReserve ? Icons.bookmark_add_outlined : Icons.check_circle_outline), label: Text(canReserve ? 'Reserve meal' : 'Published offer'))),
  ])));
}

class ReservationsPage extends StatefulWidget { const ReservationsPage({super.key}); @override State<ReservationsPage> createState() => _ReservationsPageState(); }
class _ReservationsPageState extends State<ReservationsPage> {
  late Future<dynamic> future;
  @override void initState() { super.initState(); future = Api.get('/reservations/mine'); }
  void refresh() => setState(() => future = Api.get('/reservations/mine'));
  @override Widget build(BuildContext context) => FutureBuilder<dynamic>(future: future, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: orange));
    if (snapshot.hasError) return ErrorState(message: Api.message(snapshot.error!), onRetry: refresh);
    final rows = (snapshot.data as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    return RefreshIndicator(onRefresh: () async { refresh(); await future; }, child: ListView(padding: const EdgeInsets.all(18), children: [
      Row(children: [const Expanded(child: SectionHeading('My bookings', 'Only actual reservations appear here.')), IconButton(onPressed: refresh, icon: const Icon(Icons.refresh))]),
      if (rows.isEmpty) const EmptyState(icon: Icons.receipt_long, title: 'No bookings yet', subtitle: 'Reserve a meal from Campus offers to see it here.'),
      ...rows.map((r) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12), child: ListTile(leading: const CircleAvatar(child: Icon(Icons.restaurant)), title: Text('Meal reservation • ${r['quantity']} item(s)'), subtitle: Text('₹${r['total_price']}  •  ${r['created_at'] ?? ''}'), trailing: StatusPill(status: r['status']?.toString() ?? 'reserved')))),
    ]));
  });
}

class RestaurantHome extends StatelessWidget {
  final Map<String, dynamic> profile; const RestaurantHome({super.key, required this.profile});
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const SectionHeading('Restaurant workspace', 'Manage your campus kitchen.'),
    Card(color: Colors.white, elevation: 0, child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(profile['name']?.toString() ?? 'Restaurant partner', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)), const SizedBox(height: 6), const Text('Your restaurant profile is subject to campus admin approval.', style: TextStyle(color: muted))]))),
    ActionCard(icon: Icons.add_business, title: 'Restaurant profile', subtitle: 'Create or view your restaurant profile.', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RestaurantForm()))),
    ActionCard(icon: Icons.insights, title: 'Demand analytics', subtitle: 'See privacy-filtered campus demand.', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GenericDataPage(title: 'Demand analytics', path: '/analytics/restaurant')))),
    ActionCard(icon: Icons.auto_graph, title: 'Baseline forecast', subtitle: 'Transparent intention-count baseline.', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GenericDataPage(title: 'Baseline forecast', path: '/analytics/forecast')))),
  ]);
}

class RestaurantForm extends StatefulWidget { const RestaurantForm({super.key}); @override State<RestaurantForm> createState() => _RestaurantFormState(); }
class _RestaurantFormState extends State<RestaurantForm> {
  final name = TextEditingController(), address = TextEditingController(), desc = TextEditingController(), campus = TextEditingController(text: 'SVECW'); String error = ''; bool busy = false;
  @override void dispose() { name.dispose(); address.dispose(); desc.dispose(); campus.dispose(); super.dispose(); }
  Future<void> save() async { setState(() { busy = true; error = ''; }); try { await Api.post('/restaurants', {'name': name.text.trim(), 'address': address.text.trim(), 'description': desc.text.trim(), 'campus_id': campus.text.trim(), 'cuisine': []}); if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Restaurant profile submitted for approval.'))); Navigator.pop(context); } } catch (e) { if (mounted) setState(() => error = Api.message(e)); } finally { if (mounted) setState(() => busy = false); } }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Restaurant profile')), body: ListView(padding: const EdgeInsets.all(20), children: [const Text('Tell students and campus administrators about your kitchen.'), const SizedBox(height: 16), _input(name, 'Restaurant name'), _input(address, 'Address'), _input(desc, 'Description'), _input(campus, 'Campus ID'), if (error.isNotEmpty) Text(error, style: const TextStyle(color: Colors.red)), const SizedBox(height: 12), FilledButton(onPressed: busy ? null : save, child: busy ? const CircularProgressIndicator(color: Colors.white) : const Text('Submit for approval'))]));
}

class RestaurantOffersPage extends StatefulWidget { const RestaurantOffersPage({super.key}); @override State<RestaurantOffersPage> createState() => _RestaurantOffersPageState(); }
class _RestaurantOffersPageState extends State<RestaurantOffersPage> {
  late Future<dynamic> future; @override void initState() { super.initState(); future = Api.get('/offers/mine'); }
  void refresh() => setState(() => future = Api.get('/offers/mine'));
  @override Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(backgroundColor: orange, foregroundColor: Colors.white, onPressed: () async { final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const CreateOfferForm())); if (saved == true) refresh(); }, icon: const Icon(Icons.add), label: const Text('New offer')),
    body: FutureBuilder<dynamic>(future: future, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: orange));
      if (snapshot.hasError) return ErrorState(message: Api.message(snapshot.error!), onRetry: refresh);
      final rows = (snapshot.data as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      return RefreshIndicator(onRefresh: () async { refresh(); await future; }, child: ListView(padding: const EdgeInsets.all(18), children: [const SectionHeading('My offers', 'Publish value meals for your campus.'), if (rows.isEmpty) const EmptyState(icon: Icons.local_offer_outlined, title: 'No offers published', subtitle: 'Create an offer after your restaurant is approved.'), ...rows.map((r) => OfferCard(offer: r, onReserve: () {}, canReserve: false))]));
    }),
  );
}
class CreateOfferForm extends StatefulWidget { const CreateOfferForm({super.key}); @override State<CreateOfferForm> createState() => _CreateOfferFormState(); }
class _CreateOfferFormState extends State<CreateOfferForm> {
  final title = TextEditingController(), description = TextEditingController(), price = TextEditingController(text: '60'), original = TextEditingController(text: '80'), quantity = TextEditingController(text: '20');
  DateTime date = DateTime.now().add(const Duration(days: 1)); String category = 'south_indian', slot = 'lunch', error = ''; bool busy = false;
  @override void dispose() { title.dispose(); description.dispose(); price.dispose(); original.dispose(); quantity.dispose(); super.dispose(); }
  Future<void> save() async {
    final p = int.tryParse(price.text), op = int.tryParse(original.text), q = int.tryParse(quantity.text);
    if (title.text.trim().length < 3 || p == null || q == null || p < 1 || q < 1 || (op != null && p > op)) { setState(() => error = 'Enter a valid title, price, quantity and original price.'); return; }
    setState(() { busy = true; error = ''; });
    try { await Api.post('/offers', {'title': title.text.trim(), 'description': description.text.trim(), 'price': p, 'original_price': op, 'category': category, 'meal_slot': slot, 'available_quantity': q, 'valid_date': '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'}); if (mounted) Navigator.pop(context, true); }
    catch (e) { if (mounted) setState(() => error = Api.message(e)); } finally { if (mounted) setState(() => busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Create campus offer')), body: ListView(padding: const EdgeInsets.all(20), children: [
    _input(title, 'Offer title'), _input(description, 'Description'), _input(price, 'Offer price (₹)', type: TextInputType.number), _input(original, 'Original price (₹)', type: TextInputType.number), _input(quantity, 'Available quantity', type: TextInputType.number),
    _dropdown('Category', category, const {'south_indian':'South Indian','north_indian':'North Indian','biryani':'Biryani','chinese':'Chinese','fast_food':'Fast food','healthy':'Healthy','snacks':'Snacks','other':'Other'}, (v) => setState(() => category = v)),
    _dropdown('Meal slot', slot, const {'breakfast':'Breakfast','lunch':'Lunch','evening_snack':'Evening snack','dinner':'Dinner'}, (v) => setState(() => slot = v)),
    ListTile(title: const Text('Offer date'), subtitle: Text('${date.day}/${date.month}/${date.year}'), trailing: const Icon(Icons.calendar_month), onTap: () async { final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 60))); if (d != null) setState(() => date = d); }),
    if (error.isNotEmpty) Text(error, style: const TextStyle(color: Colors.red)), const SizedBox(height: 12), FilledButton(onPressed: busy ? null : save, child: busy ? const CircularProgressIndicator(color: Colors.white) : const Text('Publish offer')),
  ]));
}
class RestaurantBookingsPage extends StatefulWidget { const RestaurantBookingsPage({super.key}); @override State<RestaurantBookingsPage> createState() => _RestaurantBookingsPageState(); }
class _RestaurantBookingsPageState extends State<RestaurantBookingsPage> {
  late Future<dynamic> future; @override void initState() { super.initState(); future = Api.get('/reservations/restaurant'); }
  void refresh() => setState(() => future = Api.get('/reservations/restaurant'));
  Future<void> updateStatus(String id, String status) async { try { await Api.patch('/reservations/$id/status', {'status': status}); refresh(); } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(Api.message(e)))); } }
  @override Widget build(BuildContext context) => FutureBuilder<dynamic>(future: future, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: orange));
    if (snapshot.hasError) return ErrorState(message: Api.message(snapshot.error!), onRetry: refresh);
    final rows = (snapshot.data as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    return RefreshIndicator(onRefresh: () async { refresh(); await future; }, child: ListView(padding: const EdgeInsets.all(18), children: [const SectionHeading('Meal reservations', 'Confirm fulfilment after handing over the meal.'), if (rows.isEmpty) const EmptyState(icon: Icons.receipt_long, title: 'No reservations yet', subtitle: 'Student reservations will appear here.'), ...rows.map((r) => Card(color: Colors.white, margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Quantity: ${r['quantity']}', style: const TextStyle(fontWeight: FontWeight.w900)), Text('Total: ₹${r['total_price']}', style: const TextStyle(color: muted)), StatusPill(status: r['status']?.toString() ?? 'reserved'), if (r['status'] == 'reserved') Align(alignment: Alignment.centerRight, child: FilledButton.tonal(onPressed: () => updateStatus(r['id'].toString(), 'fulfilled'), child: const Text('Mark fulfilled')))]))))]));
  });
}
class AdminHome extends StatelessWidget { const AdminHome({super.key}); @override Widget build(BuildContext context) => const GenericDataPage(title: 'Platform overview', path: '/admin/dashboard'); }

class AdminRestaurantsPage extends StatefulWidget { const AdminRestaurantsPage({super.key}); @override State<AdminRestaurantsPage> createState() => _AdminRestaurantsPageState(); }
class _AdminRestaurantsPageState extends State<AdminRestaurantsPage> {
  late Future<dynamic> future; @override void initState() { super.initState(); future = Api.get('/admin/restaurants/pending'); }
  void refresh() => setState(() => future = Api.get('/admin/restaurants/pending'));
  Future<void> decide(String id, String status) async { try { await Api.patch('/admin/restaurants/$id/decision', {'status': status}); refresh(); } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(Api.message(e)))); } }
  @override Widget build(BuildContext context) => FutureBuilder<dynamic>(future: future, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: orange));
    if (snapshot.hasError) return ErrorState(message: Api.message(snapshot.error!), onRetry: refresh);
    final rows = (snapshot.data as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const SectionHeading('Restaurant approvals', 'Review new campus restaurant partners.'),
        if (rows.isEmpty)
          const EmptyState(icon: Icons.verified_outlined, title: 'All caught up', subtitle: 'There are no pending restaurant approvals.'),
        ...rows.map((r) => Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r['name']?.toString() ?? 'Restaurant', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                Text(r['address']?.toString() ?? '', style: const TextStyle(color: muted)),
                Text('Campus: ${r['campus_id'] ?? ''}'),
                Row(children: [
                  TextButton(onPressed: () => decide(r['id'].toString(), 'rejected'), child: const Text('Reject')),
                  const Spacer(),
                  FilledButton(onPressed: () => decide(r['id'].toString(), 'approved'), child: const Text('Approve')),
                ]),
              ],
            ),
          ),
        )),
      ],
    );
  });
}

class GenericDataPage extends StatefulWidget { final String title, path; const GenericDataPage({super.key, required this.title, required this.path}); @override State<GenericDataPage> createState() => _GenericDataPageState(); }
class _GenericDataPageState extends State<GenericDataPage> {
  late Future<dynamic> future; @override void initState() { super.initState(); future = Api.get(widget.path); }
  void refresh() => setState(() => future = Api.get(widget.path));
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: cream, body: FutureBuilder<dynamic>(future: future, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: orange));
    if (snapshot.hasError) return ErrorState(message: Api.message(snapshot.error!), onRetry: refresh);
    final data = snapshot.data;
    return RefreshIndicator(onRefresh: () async { refresh(); await future; }, child: ListView(padding: const EdgeInsets.all(18), children: [Row(children: [Expanded(child: SectionHeading(widget.title, 'Live information from CampusBite.')), IconButton(onPressed: refresh, icon: const Icon(Icons.refresh))]), if (data is List && data.isEmpty) const EmptyState(icon: Icons.inbox_outlined, title: 'Nothing to show yet', subtitle: 'When records are available, they will appear here.'), if (data is List) ...data.whereType<Map>().map((e) => _DataRecord(data: Map<String, dynamic>.from(e))), if (data is Map) ...data.entries.map((e) => _MetricTile(label: _pretty(e.key), value: e.value.toString()))]));
  }));
}
class _DataRecord extends StatelessWidget { final Map<String, dynamic> data; const _DataRecord({required this.data}); @override Widget build(BuildContext context) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: data.entries.where((e) => !{'id', '_id', 'password_hash'}.contains(e.key)).map((e) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('${_pretty(e.key)}: ${e.value}', style: const TextStyle(color: ink)))).toList()))); }
class _MetricTile extends StatelessWidget { final String label, value; const _MetricTile({required this.label, required this.value}); @override Widget build(BuildContext context) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 9), child: ListTile(title: Text(label, style: const TextStyle(color: muted)), trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: ink)))); }
class EmptyState extends StatelessWidget { final IconData icon; final String title, subtitle; const EmptyState({super.key, required this.icon, required this.title, required this.subtitle}); @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 20), child: Column(children: [Icon(icon, size: 48, color: muted), const SizedBox(height: 14), Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: ink), textAlign: TextAlign.center), const SizedBox(height: 6), Text(subtitle, style: const TextStyle(color: muted), textAlign: TextAlign.center)])); }
class ErrorState extends StatelessWidget { final String message; final VoidCallback onRetry; const ErrorState({super.key, required this.message, required this.onRetry}); @override Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.cloud_off, color: orange, size: 42), const SizedBox(height: 12), const Text('Could not load this page', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)), const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: muted)), const SizedBox(height: 14), OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Try again'))]))); }
class StatusPill extends StatelessWidget { final String status; const StatusPill({super.key, required this.status}); @override Widget build(BuildContext context) { final good = {'active', 'approved', 'fulfilled', 'reserved'}.contains(status); return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: (good ? green : orange).withValues(alpha: .10), borderRadius: BorderRadius.circular(30)), child: Text(_pretty(status), style: TextStyle(color: good ? green : orange, fontSize: 11, fontWeight: FontWeight.w800))); } }
String _pretty(Object? value) => (value?.toString() ?? '').replaceAll('_', ' ').split(' ').map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
