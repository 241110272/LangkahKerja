import 'package:flutter/material.dart';

import '../models/account.dart';
import '../services/auth.dart';
import '../services/local_database.dart';
import '../theme.dart';
import '../widgets/brand.dart';

class _BrandOnDark extends StatelessWidget {
  const _BrandOnDark();
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.stairs_rounded, color: lime, size: 30),
      SizedBox(width: 8),
      Text(
        'LangkahKerja',
        style: TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -.8,
        ),
      ),
    ],
  );
}

class _AuthLayout extends StatelessWidget {
  const _AuthLayout({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final form = _AuthFormPanel(
        title: title,
        subtitle: subtitle,
        child: child,
      );
      if (constraints.maxWidth < 900) {
        return Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [const Brand(), const SizedBox(height: 28), form],
              ),
            ),
          ),
        );
      }
      return Scaffold(
        body: Row(
          children: [
            Expanded(
              flex: 5,
              child: Container(
                color: plum,
                padding: const EdgeInsets.all(48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _BrandOnDark(),
                    const Spacer(),
                    const Text(
                      'Langkah kecil,\npekerjaan besar.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        height: 1.05,
                        letterSpacing: -2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Temukan lowongan, catat lamaran, dan kelola proses kerja dari satu tempat.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        height: 1.6,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Satu akun untuk pencari kerja dan perusahaan.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .55),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 6,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(40),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: form,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _AuthFormPanel extends StatelessWidget {
  const _AuthFormPanel({
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 30,
          height: 1.1,
          letterSpacing: -1.3,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        subtitle,
        style: const TextStyle(fontSize: 13, color: muted, height: 1.55),
      ),
      const SizedBox(height: 24),
      child,
    ],
  );
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: dangerSoft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline_rounded, size: 18, color: dangerColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: dangerColor,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});
  final AuthController auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool obscure = true, busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void fillDemo(String emailValue) {
    setState(() {
      email.text = emailValue;
      password.text = LocalDatabase.demoPassword;
      error = null;
    });
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate() || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.auth.signIn(email.text, password.text);
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = 'Belum dapat masuk. Coba lagi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthLayout(
    title: 'Selamat datang kembali.',
    subtitle:
        'Masuk untuk mencari lowongan atau mengelola lowongan perusahaanmu.',
    child: Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) _ErrorBox(error!),
          TextFormField(
            key: const ValueKey('login-email'),
            controller: email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Isi email.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('login-password'),
            controller: password,
            obscureText: obscure,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => submit(),
            decoration: InputDecoration(
              labelText: 'Kata sandi',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: obscure
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                onPressed: () => setState(() => obscure = !obscure),
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) =>
                value == null || value.isEmpty ? 'Isi kata sandi.' : null,
          ),
          const SizedBox(height: 18),
          FilledButton(
            key: const ValueKey('login-submit'),
            onPressed: busy ? null : submit,
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Masuk'),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Belum punya akun?',
                style: TextStyle(fontSize: 13, color: muted),
              ),
              TextButton(
                key: const ValueKey('open-register'),
                onPressed: busy
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => RegisterScreen(auth: widget.auth),
                        ),
                      ),
                child: const Text('Daftar'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Coba akun demo',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ),
              Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 12),
          _DemoAccountCard(
            key: const ValueKey('demo-seeker'),
            icon: Icons.person_search_rounded,
            role: 'Pencari Kerja',
            email: LocalDatabase.demoSeekerEmail,
            onTap: () => fillDemo(LocalDatabase.demoSeekerEmail),
          ),
          const SizedBox(height: 8),
          _DemoAccountCard(
            key: const ValueKey('demo-employer'),
            icon: Icons.business_center_outlined,
            role: 'Perusahaan',
            email: LocalDatabase.demoEmployerEmail,
            onTap: () => fillDemo(LocalDatabase.demoEmployerEmail),
          ),
          const SizedBox(height: 10),
          Text(
            'Ketuk salah satu akun demo untuk mengisi email dan kata sandi (${LocalDatabase.demoPassword}), lalu tekan Masuk. Akun tersimpan di perangkat ini.',
            style: const TextStyle(fontSize: 11, color: muted, height: 1.5),
          ),
        ],
      ),
    ),
  );
}

class _DemoAccountCard extends StatelessWidget {
  const _DemoAccountCard({
    super.key,
    required this.icon,
    required this.role,
    required this.email,
    required this.onTap,
  });
  final IconData icon;
  final String role;
  final String email;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: lavender,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: plum, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: const TextStyle(fontSize: 11, color: muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.north_west_rounded, size: 17, color: muted),
          ],
        ),
      ),
    ),
  );
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.auth});
  final AuthController auth;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  UserRole role = UserRole.seeker;
  bool obscure = true, busy = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate() || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.auth.register(
        name: name.text,
        email: email.text,
        password: password.text,
        role: role,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Akun belum dapat dibuat. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthLayout(
    title: 'Buat akun baru.',
    subtitle: 'Pilih jenis akun, lalu isi data yang diperlukan.',
    child: Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null) _ErrorBox(error!),
          const Text(
            'Daftar sebagai',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final cards = [
                _RoleCard(
                  key: const ValueKey('role-seeker'),
                  icon: Icons.person_search_rounded,
                  title: 'Pencari Kerja',
                  description: 'Cari lowongan dan catat lamaran.',
                  selected: role == UserRole.seeker,
                  onTap: () => setState(() => role = UserRole.seeker),
                ),
                _RoleCard(
                  key: const ValueKey('role-employer'),
                  icon: Icons.business_center_outlined,
                  title: 'Perusahaan',
                  description: 'Pasang lowongan dan catat pelamar.',
                  selected: role == UserRole.employer,
                  onTap: () => setState(() => role = UserRole.employer),
                ),
              ];
              if (constraints.maxWidth < 390) {
                return Column(
                  children: [
                    cards.first,
                    const SizedBox(height: 10),
                    cards.last,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards.first),
                  const SizedBox(width: 10),
                  Expanded(child: cards.last),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const ValueKey('register-name'),
            controller: name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: role == UserRole.employer
                  ? 'Nama perusahaan'
                  : 'Nama lengkap',
              prefixIcon: Icon(
                role == UserRole.employer
                    ? Icons.business_outlined
                    : Icons.person_outline_rounded,
              ),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? (role == UserRole.employer
                      ? 'Isi nama perusahaan.'
                      : 'Isi nama lengkap.')
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('register-email'),
            controller: email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Isi email.';
              if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
                return 'Masukkan email yang valid.';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('register-password'),
            controller: password,
            obscureText: obscure,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Kata sandi',
              helperText: 'Minimal 8 karakter.',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: obscure
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                onPressed: () => setState(() => obscure = !obscure),
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) => value == null || value.length < 8
                ? 'Kata sandi minimal 8 karakter.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('register-confirm'),
            controller: confirm,
            obscureText: obscure,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => submit(),
            decoration: const InputDecoration(
              labelText: 'Ulangi kata sandi',
              prefixIcon: Icon(Icons.lock_reset_rounded),
            ),
            validator: (value) =>
                value != password.text ? 'Kata sandi belum sama.' : null,
          ),
          const SizedBox(height: 18),
          FilledButton(
            key: const ValueKey('register-submit'),
            onPressed: busy ? null : submit,
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    role == UserRole.employer
                        ? 'Daftar sebagai Perusahaan'
                        : 'Daftar sebagai Pencari Kerja',
                  ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Sudah punya akun?',
                style: TextStyle(fontSize: 13, color: muted),
              ),
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Masuk'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? lavender.withValues(alpha: .65) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? plum : line,
          width: selected ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: plum),
                  const Spacer(),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: 19,
                    color: selected ? plum : muted,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: const TextStyle(fontSize: 11, color: muted, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
