import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/university_sign_in_button.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/form_error_banner.dart';

/// Register screen — collects name, email, password, and role,
/// then creates a Firebase Auth account and saves the profile to Firestore.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedRole = 'student'; // default role
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _errorMessage;

  // Available roles in the BSU campus community
  static const List<Map<String, dynamic>> _roles = [
    {'value': 'student', 'label': 'Student', 'icon': Icons.school_outlined},
    {
      'value': 'teacher',
      'label': 'Teacher',
      'icon': Icons.cast_for_education_outlined,
    },
    {'value': 'staff', 'label': 'Staff', 'icon': Icons.badge_outlined},
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ─── Actions ────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (context.read<AuthProvider>().isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final error = await authProvider.register(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      role: _selectedRole,
    );

    if (error != null && mounted) {
      setState(() => _errorMessage = error);
    } else if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _continueWithUniversityAccount() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);
    final auth = context.read<AuthProvider>();
    final error = await auth.signInWithUniversityGoogle();
    if (!mounted) return;
    if (error != null) {
      setState(() => _errorMessage = error);
    } else if (auth.isLoggedIn) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  // ─── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      appBar: campusPageBar(context, 'Create Account'),
      body: CampusFormBody(
        header: const CampusCallout(
          icon: Icons.person_add_alt_1_rounded,
          title: 'Join FindIt BSU',
          message:
              'Use a university account to report and recover lost items on campus.',
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              UniversitySignInButton(
                primary: true,
                isLoading: isLoading,
                onPressed: isLoading ? null : _continueWithUniversityAccount,
              ),
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'Staff using another email: ask a FindIt-BSU administrator to approve your account, then sign in with Google or use Forgot password.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: FormErrorBanner(message: _errorMessage!),
                ),
              ],
              if (UniversitySignInButton.isSupported) ...[
                const SizedBox(height: 22),
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'Or register with email',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
              ],

              // ── Role Selector ────────────────────────────────────────
              Text(
                'I am a...',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              _buildRoleSelector(colorScheme),
              const SizedBox(height: 24),

              // ── Name Field ───────────────────────────────────────────
              _buildTextField(
                id: 'register_name',
                controller: _nameController,
                label: 'Full name',
                icon: Icons.person_outline,
                action: TextInputAction.next,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Please enter your full name.';
                  }
                  if (v.trim().length > 200) {
                    return 'Use a name of 200 characters or fewer.';
                  }
                  if (v.trim().length < 2) {
                    return 'Name must be at least 2 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // ── Email Field ──────────────────────────────────────────
              _buildTextField(
                id: 'register_email',
                controller: _emailController,
                label: 'University email',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                action: TextInputAction.next,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Please enter your email.';
                  }
                  final email = v.trim().toLowerCase();
                  final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                  if (!emailRegex.hasMatch(email)) {
                    return 'Please enter a valid email address.';
                  }
                  if (!email.endsWith('@g.batstate-u.edu.ph')) {
                    return 'Must be an official @g.batstate-u.edu.ph email address.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // ── Password Field ───────────────────────────────────────
              _buildPasswordField(
                id: 'register_password',
                controller: _passwordController,
                label: 'Password',
                obscure: _obscurePassword,
                onToggle: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                action: TextInputAction.next,
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Please enter a password.';
                  }
                  if (v.length < 6) {
                    return 'Password must be at least 6 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // ── Confirm Password Field ───────────────────────────────
              _buildPasswordField(
                id: 'register_confirm_password',
                controller: _confirmPasswordController,
                label: 'Confirm password',
                obscure: _obscureConfirm,
                onToggle: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
                action: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Please confirm your password.';
                  }
                  if (v != _passwordController.text) {
                    return 'Passwords do not match.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // ── Register Button ──────────────────────────────────────
              FilledButton(
                onPressed: isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Create Account',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(height: 20),

              // ── Login Link ───────────────────────────────────────────
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Already have an account? ',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: Text(
                      'Log In',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Widget Helpers ─────────────────────────────────────────────────────

  /// Segmented role selector: Student / Teacher / Staff
  Widget _buildRoleSelector(ColorScheme colors) => Wrap(
    spacing: 8,
    runSpacing: 6,
    children: [
      for (final role in _roles)
        ChoiceChip(
          avatar: Icon(
            role['icon'] as IconData,
            size: 17,
            color: colors.primary,
          ),
          label: Text(role['label'] as String),
          selected: _selectedRole == role['value'],
          onSelected: (_) =>
              setState(() => _selectedRole = role['value'] as String),
          showCheckmark: false,
          shape: const StadiumBorder(),
        ),
    ],
  );

  Widget _buildTextField({
    required String id,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction action = TextInputAction.next,
    void Function(String)? onSubmitted,
  }) {
    return TextFormField(
      key: Key(id),
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: action,
      onFieldSubmitted: onSubmitted,
      autocorrect: false,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: validator,
    );
  }

  Widget _buildPasswordField({
    required String id,
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
    TextInputAction action = TextInputAction.next,
    void Function(String)? onSubmitted,
  }) {
    return TextFormField(
      key: Key(id),
      controller: controller,
      obscureText: obscure,
      textInputAction: action,
      onFieldSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outlined),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: onToggle,
        ),
      ),
      validator: validator,
    );
  }
}
