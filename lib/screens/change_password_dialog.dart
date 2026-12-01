import 'package:flutter/material.dart';
import '../data/api_client.dart';

/// Asks for a new password and saves it. Pass [current] when it is already known (first sign-in, forced);
/// leave it out to also ask for the current password (Settings, optional). Returns the new password, or null if cancelled.
Future<String?> chooseOwnPassword(BuildContext context, {String? current}) {
  final forced = current != null;
  final old = TextEditingController();
  final next = TextEditingController();
  final again = TextEditingController();
  String? error;
  bool busy = false;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    isDismissible: !forced,
    enableDrag: !forced,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(forced ? 'Choose your password' : 'Change password', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(
                  forced ? 'The school gave you a first password. Choose your own to continue.' : 'Use 8 or more characters, with letters and digits.',
                  style: const TextStyle(color: Colors.black54, fontSize: 14),
                ),
                const SizedBox(height: 18),
                if (!forced) ...[_field(old, 'Current password'), const SizedBox(height: 12)],
                _field(next, 'New password'),
                const SizedBox(height: 12),
                _field(again, 'Repeat new password'),
                if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 13))),
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (!forced) ...[
                      Expanded(child: OutlinedButton(onPressed: busy ? null : () => Navigator.pop(ctx), child: const Text('Cancel'))),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        onPressed: busy
                            ? null
                            : () async {
                                if (next.text != again.text) return set(() => error = 'The two passwords do not match');
                                set(() {
                                  busy = true;
                                  error = null;
                                });
                                try {
                                  await ApiClient.instance.post('/users/me/password', {'currentPassword': current ?? old.text, 'newPassword': next.text});
                                  if (ctx.mounted) Navigator.pop(ctx, next.text);
                                } catch (e) {
                                  set(() {
                                    busy = false;
                                    error = e is ApiException ? e.message : 'Could not save the password';
                                  });
                                }
                              },
                        child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)) : Text(forced ? 'Save and continue' : 'Save'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _field(TextEditingController c, String label) => _PasswordField(controller: c, label: label);

/// A password box with an eye to show or hide what is typed.
class _PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  const _PasswordField({required this.controller, required this.label});

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hide = true;

  @override
  Widget build(BuildContext context) => TextField(
        controller: widget.controller,
        obscureText: _hide,
        decoration: InputDecoration(
          labelText: widget.label,
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _hide = !_hide),
          ),
          filled: true,
          fillColor: const Color(0xFFF6F7F5),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      );
}

/// "Log out?" as a bottom sheet. Returns true when the person confirms.
Future<bool> confirmLogout(BuildContext context) async {
  final yes = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.logout, size: 32, color: Colors.redAccent),
            const SizedBox(height: 12),
            const Text('Log out?', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('You will need to sign in again to access the app.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 14)),
            const SizedBox(height: 22),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent, minimumSize: const Size.fromHeight(50)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Log out', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)), onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ],
        ),
      ),
    ),
  );
  return yes == true;
}
