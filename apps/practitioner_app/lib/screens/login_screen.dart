import 'package:flutter/material.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
import '../ui/shadcn_ui.dart';

class LoginScreen extends StatefulWidget {
  final PortalState state;

  const LoginScreen({super.key, required this.state});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  bool _obscure = true;
  bool _showServer = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _urlCtrl.text = widget.state.baseUrl;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Please enter both email and password.');
      return;
    }

    setState(() => _error = null);
    if (_urlCtrl.text.trim().isNotEmpty) {
      await widget.state.setBaseUrl(_urlCtrl.text.trim());
    }

    try {
      await widget.state.login(email, pass);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    }
  }

  Future<void> _forgotPassword() async {
    final ctrl = TextEditingController(text: _emailCtrl.text.trim());
    final sent = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Password', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: ShadInput(
          label: 'Account Email',
          controller: ctrl,
          hint: 'you@example.com',
          keyboardType: TextInputType.emailAddress,
        ),
        actions: [
          ShadButton(
            label: 'Cancel',
            variant: ShadButtonVariant.outline,
            compact: true,
            onPressed: () => Navigator.pop(ctx),
          ),
          ShadButton(
            label: 'Send Reset Link',
            compact: true,
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (sent == null || sent.isEmpty || !mounted) return;
    try {
      final msg = await widget.state.api.forgotPassword(sent);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [s.accent.withValues(alpha: s.isDark ? 0.14 : 0.07), s.bg, s.bg],
          ),
        ),
        child: SafeArea(
          child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const BrandLogo(size: 40),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ProfilEase Desk',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: s.textPrimary,
                            ),
                          ),
                          Text(
                            'Practitioner Workspace',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: s.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ShadCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Welcome back',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: s.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sign in to manage bookings, services, and client schedules.',
                          style: TextStyle(fontSize: 12.5, color: s.textMuted, height: 1.4),
                        ),
                        const SizedBox(height: 20),
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: s.danger.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: s.danger.withValues(alpha: 0.25)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.error_outline, size: 17, color: s.danger),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: TextStyle(color: s.danger, fontSize: 12.5, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        ShadInput(
                          label: 'Email Address',
                          controller: _emailCtrl,
                          hint: 'you@clinic.com',
                          keyboardType: TextInputType.emailAddress,
                          prefix: Icon(Icons.email_outlined, size: 17, color: s.textMuted),
                        ),
                        const SizedBox(height: 14),
                        ShadInput(
                          label: 'Password',
                          controller: _passCtrl,
                          hint: '••••••••',
                          obscureText: _obscure,
                          onSubmitted: (_) => _submit(),
                          prefix: Icon(Icons.lock_outline, size: 17, color: s.textMuted),
                          suffix: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              size: 17,
                              color: s.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: _forgotPassword,
                            child: Text(
                              'Forgot password?',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: s.accent),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        ShadButton(
                          label: 'Sign In',
                          icon: Icons.arrow_forward_rounded,
                          loading: widget.state.isLoading,
                          fullWidth: true,
                          onPressed: _submit,
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: ShadButton(
                            label: _showServer ? 'Hide Server URL' : 'Server Settings',
                            icon: Icons.dns_outlined,
                            variant: ShadButtonVariant.ghost,
                            compact: true,
                            onPressed: () => setState(() => _showServer = !_showServer),
                          ),
                        ),
                        if (_showServer) ...[
                          const SizedBox(height: 10),
                          ShadInput(
                            label: 'Portal Server URL',
                            controller: _urlCtrl,
                            hint: 'https://profilease.byfaraaz.com',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user_outlined, size: 14, color: s.textMuted),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Synced in real time with your live portfolio',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: s.textMuted),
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
      ),
    );
  }
}
