import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/api_client.dart';
import '../data/session.dart';
import '../data/mock_data.dart';
import '../data/school_repository.dart';
import '../models/models.dart';
import '../providers/providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  Role _role = Role.parent;
  final _usernameController = TextEditingController();
  final _identifierController = TextEditingController(); // admission no. (parent) or registered phone (teacher)
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final username = _usernameController.text.trim();
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text.trim();
    if (username.isEmpty || identifier.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fill in every field.')));
      return;
    }
    setState(() => _loading = true);
    try {
      final body = await ApiClient.instance.post('/auth/register', {
        'username': username,
        'password': password,
        'role': _role == Role.parent ? 'PARENT' : 'TEACHER',
        if (_role == Role.parent) 'admissionNo': identifier,
        if (_role == Role.teacher) 'staffPhone': identifier,
      }) as Map<String, dynamic>;
      ApiClient.instance.token = body['token'] as String;

      // Registration doesn't return the full staff/student record, so look it up via login.
      final loginBody = await ApiClient.instance.post('/auth/login', {'username': username, 'password': password}) as Map<String, dynamic>;
      final user = loginBody['user'] as Map<String, dynamic>;
      ApiClient.instance.token = loginBody['token'] as String;
      final error = _role == Role.parent
          ? await loadParentSession(user['student'] as Map<String, dynamic>)
          : await loadTeacherSession(user['staff'] as Map<String, dynamic>);
      if (error != null) throw ApiException(error);

      await saveSession(loginBody['token'] as String, _role, user);
      final name = _role == Role.parent ? "${kMyChild.name}'s Parent" : kClassTeacher;
      ref.read(currentUserProvider.notifier).state = AppUser(name: name, role: _role);
      if (mounted) context.go(_role == Role.parent ? '/parent' : '/teacher');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ApiException ? e.message : 'Registration failed: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final headerHeight = MediaQuery.sizeOf(context).height * 0.28;
    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0),
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
                          ),
                          child: ClipOval(
                            child: Image.asset('assets/logo.png', width: 44, height: 44, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text('Create Account', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                        const SizedBox(height: 2),
                        const Text('Register as a parent or teacher', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                children: [
                  Expanded(child: _RoleCard(role: Role.parent, selected: _role == Role.parent, onTap: () => setState(() => _role = Role.parent))),
                  const SizedBox(width: 12),
                  Expanded(child: _RoleCard(role: Role.teacher, selected: _role == Role.teacher, onTap: () => setState(() => _role = Role.teacher))),
                ],
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _usernameController,
                decoration: InputDecoration(
                  labelText: 'Choose a username',
                  prefixIcon: const Icon(Icons.person_outline),
                  filled: true,
                  fillColor: const Color(0xFFF6F7F5),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _identifierController,
                keyboardType: _role == Role.parent ? TextInputType.text : TextInputType.phone,
                decoration: InputDecoration(
                  labelText: _role == Role.parent ? "Child's admission number" : 'Your registered phone number',
                  helperText: _role == Role.parent
                      ? 'As given on the admission form — links this login to your child.'
                      : 'Must match the phone number the school has on file for you.',
                  helperMaxLines: 2,
                  prefixIcon: Icon(_role == Role.parent ? Icons.badge_outlined : Icons.phone_outlined),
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
                  onPressed: _loading ? null : _register,
                  child: _loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : const Text('Register', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(color: Colors.black54, fontSize: 13),
                      children: [
                        const TextSpan(text: 'Already have an account? '),
                        TextSpan(text: 'Sign In', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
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
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final Role role;
  final bool selected;
  final VoidCallback onTap;
  const _RoleCard({required this.role, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? scheme.primary : Colors.black12, width: selected ? 2 : 1),
          color: selected ? scheme.primary.withValues(alpha: 0.08) : Colors.white,
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: selected ? scheme.primary : Colors.black12,
              child: Icon(role == Role.parent ? Icons.family_restroom : Icons.school, color: Colors.white, size: 18),
            ),
            const SizedBox(height: 8),
            Text(role == Role.parent ? 'Parent' : 'Teacher', style: TextStyle(fontWeight: FontWeight.w600, color: selected ? scheme.primary : Colors.black87)),
          ],
        ),
      ),
    );
  }
}
