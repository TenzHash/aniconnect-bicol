import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _business = TextEditingController();
  final _password = TextEditingController();
  String _role = 'buyer';
  int? _municipalityId;
  bool _busy = false;

  static const roles = {
    'buyer': 'Buyer (restaurant, retailer, wholesaler, consumer)',
    'farmer': 'Farmer',
    'fisherman': 'Fisherman',
    'cooperative': 'Cooperative / Organization',
  };

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(repoProvider).signUp(
            email: _email.text.trim(),
            password: _password.text,
            fullName: _name.text.trim(),
            role: _role,
            phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            businessName:
                _business.text.trim().isEmpty ? null : _business.text.trim(),
            municipalityId: _municipalityId,
          );
      if (!mounted) return;
      // If email confirmation is enabled in Supabase, the session starts after confirming.
      showSnack(context, 'Account created. Check your email if confirmation is required.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final munis = ref.watch(municipalitiesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: _role,
            decoration: const InputDecoration(labelText: 'I am a'),
            items: roles.entries
                .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)))
                .toList(),
            onChanged: (v) => setState(() => _role = v!),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Full name'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _business,
            decoration: InputDecoration(
                labelText: _role == 'buyer'
                    ? 'Business name (optional)'
                    : 'Farm / business name (optional)'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Mobile number'),
          ),
          const SizedBox(height: 12),
          munis.when(
            data: (list) => DropdownButtonFormField<int>(
              value: _municipalityId,
              decoration: const InputDecoration(labelText: 'Municipality'),
              items: list
                  .map((m) => DropdownMenuItem(value: m.id, child: Text(m.label)))
                  .toList(),
              onChanged: (v) => setState(() => _municipalityId = v),
              validator: (v) => v == null ? 'Select your municipality' : null,
            ),
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text(friendlyError(e)),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
            validator: (v) =>
                (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password (min. 6 characters)'),
            validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(
                    height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Sign up'),
          ),
        ]),
      ),
    );
  }
}
