import 'package:flutter/material.dart';
import '../../services/portal_state.dart';
import '../../ui/shadcn_ui.dart';

Future<void> showChangePasswordSheet(BuildContext context, PortalState state) async {
  final s = ShadThemeData.of(context);
  final curCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  bool obscureCur = true;
  bool obscureNew = true;
  bool saving = false;
  String? errorMsg;

  final updated = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: s.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 12,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: s.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: s.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.lock_reset_outlined, color: s.accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Change Password',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: s.textPrimary),
                          ),
                          Text(
                            'Use at least 6 characters for your account.',
                            style: TextStyle(fontSize: 12, color: s.textMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 20, color: s.textMuted),
                      onPressed: saving ? null : () => Navigator.pop(ctx, false),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (errorMsg != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: s.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: s.danger.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      errorMsg!,
                      style: TextStyle(fontSize: 12.5, color: s.danger, fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                ShadInput(
                  label: 'Current Password',
                  controller: curCtrl,
                  hint: 'Enter current password',
                  obscureText: obscureCur,
                  prefix: Icon(Icons.lock_outline, size: 17, color: s.textMuted),
                  suffix: IconButton(
                    icon: Icon(
                      obscureCur ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 18,
                      color: s.textMuted,
                    ),
                    onPressed: () => setModalState(() => obscureCur = !obscureCur),
                  ),
                ),
                const SizedBox(height: 14),
                ShadInput(
                  label: 'New Password',
                  controller: newCtrl,
                  hint: 'Enter new password',
                  obscureText: obscureNew,
                  prefix: Icon(Icons.vpn_key_outlined, size: 17, color: s.textMuted),
                  suffix: IconButton(
                    icon: Icon(
                      obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 18,
                      color: s.textMuted,
                    ),
                    onPressed: () => setModalState(() => obscureNew = !obscureNew),
                  ),
                ),
                const SizedBox(height: 18),
                ShadButton(
                  label: saving ? 'Updating Password...' : 'Update Password',
                  loading: saving,
                  fullWidth: true,
                  onPressed: saving
                      ? null
                      : () async {
                          final cur = curCtrl.text;
                          final next = newCtrl.text;
                          if (cur.isEmpty || next.length < 6) {
                            setModalState(() {
                              errorMsg = cur.isEmpty
                                  ? 'Please enter your current password.'
                                  : 'New password must be at least 6 characters.';
                            });
                            return;
                          }
                          if (state.profile == null) return;
                          setModalState(() {
                            saving = true;
                            errorMsg = null;
                          });
                          try {
                            await state.api.changePassword(
                              profileId: state.profile!.id,
                              currentPassword: cur,
                              newPassword: next,
                            );
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } catch (e) {
                            setModalState(() {
                              saving = false;
                              errorMsg = e.toString().replaceFirst('Exception: ', '');
                            });
                          }
                        },
                ),
              ],
            ),
          );
        },
      );
    },
  );

  curCtrl.dispose();
  newCtrl.dispose();

  if (updated == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password updated successfully.')),
    );
  }
}
