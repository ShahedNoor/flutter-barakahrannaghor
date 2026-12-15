import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:barakahrannaghor/src/routing/app_routes.dart';
import '../../domain/entities/rannaghor_enums.dart';
import '../bloc/rannaghor_cubit.dart';

enum AuthSheetMode { login, signup }

Future<void> showRannaghorAuthSheet(
  BuildContext context, {
  required AuthSheetMode initialMode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _AuthSheetContent(initialMode: initialMode),
  );
}

class _AuthSheetContent extends StatefulWidget {
  const _AuthSheetContent({required this.initialMode});

  final AuthSheetMode initialMode;

  @override
  State<_AuthSheetContent> createState() => _AuthSheetContentState();
}

class _AuthSheetContentState extends State<_AuthSheetContent> {
  late AuthSheetMode _mode;
  bool _submitting = false;
  String? _error;

  // Login controllers
  final _loginIdCtrl = TextEditingController();
  final _loginPassCtrl = TextEditingController();
  bool _showLoginPass = false;

  // Signup controllers
  final _nameCtrl = TextEditingController();
  final _seatCtrl = TextEditingController();
  final _nidCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _signupPassCtrl = TextEditingController();
  bool _showSignupPass = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _loginIdCtrl.dispose();
    _loginPassCtrl.dispose();
    _nameCtrl.dispose();
    _seatCtrl.dispose();
    _nidCtrl.dispose();
    _phoneCtrl.dispose();
    _signupPassCtrl.dispose();
    super.dispose();
  }

  void _navigateByRole(UserRole role) {
    final target = switch (role) {
      UserRole.admin => AppRoutes.admin,
      UserRole.chef => AppRoutes.chef,
      UserRole.user => AppRoutes.order,
    };
    Navigator.of(context).pop();
    context.push(target);
  }

  Future<void> _submitLogin() async {
    setState(() {
      _error = null;
      _submitting = true;
    });
    final (session, error) = await context.read<RannaghorCubit>().login(
          identifier: _loginIdCtrl.text,
          password: _loginPassCtrl.text,
        );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (error != null || session == null) {
      setState(() => _error = error ?? 'লগইন করা যায়নি।');
      return;
    }
    _navigateByRole(session.role);
  }

  Future<void> _submitSignup() async {
    setState(() {
      _error = null;
      _submitting = true;
    });
    final (session, error) = await context.read<RannaghorCubit>().signupMember(
          name: _nameCtrl.text,
          seatNumber: _seatCtrl.text,
          nidNumber: _nidCtrl.text,
          phone: _phoneCtrl.text,
          password: _signupPassCtrl.text,
        );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (error != null || session == null) {
      setState(() => _error = error ?? 'নিবন্ধন করা যায়নি।');
      return;
    }
    _navigateByRole(session.role);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _mode == AuthSheetMode.login
                            ? 'অ্যাকাউন্ট লগইন'
                            : 'নতুন সদস্য সাইন আপ',
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _mode == AuthSheetMode.login
                            ? 'সিট নম্বর বা স্টাফ আইডি ও পাসওয়ার্ড দিন'
                            : 'নতুন অ্যাকাউন্ট খুলতে নিচের ঘরগুলো পূরণ করুন',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 26),
                  tooltip: 'বন্ধ করুন',
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_mode == AuthSheetMode.login) ...[
              Text('সিট নম্বর বা স্টাফ আইডি *', style: textTheme.titleSmall),
              const SizedBox(height: 6),
              TextField(
                controller: _loginIdCtrl,
                textInputAction: TextInputAction.next,
                style: textTheme.titleMedium,
                decoration: const InputDecoration(
                  hintText: 'যেমন: ১০৪ বা CHEF01',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 14),
              Text('পাসওয়ার্ড *', style: textTheme.titleSmall),
              const SizedBox(height: 6),
              TextField(
                controller: _loginPassCtrl,
                obscureText: !_showLoginPass,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submitLogin(),
                style: textTheme.titleMedium,
                decoration: InputDecoration(
                  hintText: 'আপনার পাসওয়ার্ড লিখুন',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _showLoginPass = !_showLoginPass),
                    icon: Icon(
                      _showLoginPass
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                    ),
                  ),
                ),
              ),
            ] else ...[
              Text('আপনার পূর্ণ নাম *', style: textTheme.titleSmall),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'যেমন: শাহেদ নূর',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('সিট নম্বর *', style: textTheme.titleSmall),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _seatCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'যেমন: ১০৪',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('মোবাইল নম্বর', style: textTheme.titleSmall),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: '০১৭XX-XXXXXX',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('জাতীয় পরিচয়পত্র (এনআইডি) নম্বর *',
                  style: textTheme.titleSmall),
              const SizedBox(height: 6),
              TextField(
                controller: _nidCtrl,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'কমপক্ষে ১০ সংখ্যার এনআইডি নম্বর',
                  prefixIcon: Icon(Icons.credit_card_rounded),
                ),
              ),
              const SizedBox(height: 12),
              Text('পাসওয়ার্ড * (অন্তত ৪ অক্ষর)', style: textTheme.titleSmall),
              const SizedBox(height: 6),
              TextField(
                controller: _signupPassCtrl,
                obscureText: !_showSignupPass,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submitSignup(),
                decoration: InputDecoration(
                  hintText: 'যেমন: ১২৩৪',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _showSignupPass = !_showSignupPass),
                    icon: Icon(
                      _showSignupPass
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                    ),
                  ),
                ),
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5F6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF2B8C2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded,
                        color: colors.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _submitting
                    ? null
                    : (_mode == AuthSheetMode.login
                        ? _submitLogin
                        : _submitSignup),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _mode == AuthSheetMode.login
                      ? colors.primary
                      : colors.secondary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        _mode == AuthSheetMode.login
                            ? Icons.login_rounded
                            : Icons.person_add_alt_1_rounded,
                      ),
                label: Text(
                  _submitting
                      ? 'অপেক্ষা করুন...'
                      : (_mode == AuthSheetMode.login
                          ? 'লগইন করুন'
                          : 'সাইন আপ সম্পন্ন করুন'),
                  style: textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _submitting
                  ? null
                  : () => setState(() {
                        _error = null;
                        _mode = _mode == AuthSheetMode.login
                            ? AuthSheetMode.signup
                            : AuthSheetMode.login;
                      }),
              child: Text(
                _mode == AuthSheetMode.login
                    ? 'অ্যাকাউন্ট নেই? নতুন সদস্য সাইন আপ করুন'
                    : 'আগে থেকেই অ্যাকাউন্ট আছে? লগইন করুন',
                style: textTheme.titleSmall?.copyWith(
                  color: colors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
