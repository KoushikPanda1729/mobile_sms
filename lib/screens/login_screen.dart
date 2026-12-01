import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/api_client.dart';
import '../data/mock_data.dart';
import '../data/school_repository.dart';
import '../data/session.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import 'change_password_dialog.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  Role _role = Role.parent;
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();
    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter username and password.')));
      return;
    }
    setState(() => _loading = true);
    try {
      final body = await ApiClient.instance.post('/auth/login', {'username': username, 'password': password}) as Map<String, dynamic>;
      final user = body['user'] as Map<String, dynamic>;
      final role = user['role'] as String;
      if (_role == Role.parent && role != 'PARENT') {
        throw ApiException('That account is not a parent login.');
      }
      if (_role == Role.teacher && role != 'TEACHER') {
        throw ApiException('That account is not a teacher login.');
      }
      ApiClient.instance.token = body['token'] as String;

      // The school gave this password: choose your own before anything else works.
      if (user['mustChangePassword'] == true) {
        if (!mounted) return;
        final chosen = await chooseOwnPassword(context, current: password);
        if (chosen == null) {
          ApiClient.instance.token = null;
          return;
        }
      }

      final error = _role == Role.parent
          ? await loadParentSession(user['student'] as Map<String, dynamic>)
          : await loadTeacherSession(user['staff'] as Map<String, dynamic>);
      if (error != null) {
        ApiClient.instance.token = null;
        throw ApiException(error);
      }

      await saveSession(body['token'] as String, _role, user);
      final name = _role == Role.parent ? "${kMyChild.name}'s Parent" : kClassTeacher;
      ref.read(currentUserProvider.notifier).state = AppUser(name: name, role: _role);
      if (mounted) context.go(_role == Role.parent ? '/parent' : '/teacher');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ApiException ? e.message : 'Sign in failed: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final headerHeight = MediaQuery.sizeOf(context).height * 0.4;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              height: headerHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/notice_banner.jpg', fit: BoxFit.cover),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black38, Colors.black87]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
                          ),
                          child: ClipOval(
                            child: Image.asset('assets/logo.png', width: 56, height: 56, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Saptagram Kishalaya Mission',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white, height: 1.2),
                        ),
                        const SizedBox(height: 4),
                        const Text('Usthi, 24 Parganas (S)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                          ),
                          child: const Text('Estd. 1995', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Welcome back', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: scheme.primary)),
                    const SizedBox(height: 6),
                    const Text('Sign in to continue', style: TextStyle(color: Colors.black54, fontSize: 15)),
                    const SizedBox(height: 28),
                    _RoleToggle(role: _role, onChanged: (r) => setState(() => _role = r)),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _usernameController,
                      decoration: InputDecoration(
                        labelText: _role == Role.parent ? 'Admission number' : 'Phone number',
                        prefixIcon: const Icon(Icons.person_outline),
                        filled: true,
                        fillColor: const Color(0xFFF6F7F5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF6F7F5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: _loading ? null : _signIn,
                        child: _loading
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                            : const Text('Sign In', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        _role == Role.parent
                            ? "No account? Ask the school office. Username is your child's admission number."
                            : 'No account? Ask the school office. Username is your phone number.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 40),
                    Center(
                      child: Column(
                        children: [
                          const Icon(Icons.shield_outlined, size: 18, color: Colors.black26),
                          const SizedBox(height: 6),
                          const Text('Your details stay private and secure', style: TextStyle(color: Colors.black38, fontSize: 11)),
                          const SizedBox(height: 4),
                          const Text('Saptagram Kishalaya Mission · Parent & Teacher App', style: TextStyle(color: Colors.black26, fontSize: 10)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleToggle extends StatelessWidget {
  final Role role;
  final ValueChanged<Role> onChanged;
  const _RoleToggle({required this.role, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(color: const Color(0xFFF0F1EE), borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(child: _segment(context, 'Parent', Icons.family_restroom, Role.parent, scheme)),
          Expanded(child: _segment(context, 'Teacher', Icons.school, Role.teacher, scheme)),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, String label, IconData icon, Role value, ColorScheme scheme) {
    final selected = role == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? scheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? Colors.white : Colors.black54),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: selected ? Colors.white : Colors.black54, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
