import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/auth_provider.dart';
import '../models/domain_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  OCEAN DESIGN TOKENS
// ─────────────────────────────────────────────────────────────────────────────
class _OceanColors {
  static const primaryBlue = Color(0xFF0369A1);
  static const cyanAccent = Color(0xFF06B6D4);
  static const tealAccent = Color(0xFF14B8A6);
  static const backgroundLight = Color(0xFFF0F9FF);
  static const surfaceWhite = Color(0xFFFFFFFF);
  static const mutedBlue = Color(0xFFE0F2FE);
  static const mutedBlueDarker = Color(0xFFBAE6FD);
  static const textPrimary = Color(0xFF0C4A6E);
  static const textSecondary = Color(0xFF0E7490);
  static const destructiveRed = Color(0xFFDC2626);
  static const destructiveLight = Color(0xFFFEF2F2);
  static const warningAmber = Color(0xFFF59E0B);
  static const warningLight = Color(0xFFFEF3C7);
}

// ─────────────────────────────────────────────────────────────────────────────
//  ENTRY POINT
// ─────────────────────────────────────────────────────────────────────────────
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 1, vsync: this);
  }

  // Recreates the controller on hot reload if length changed
  @override
  void reassemble() {
    super.reassemble();
    _tabController.dispose();
    _tabController = TabController(length: 1, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);
    final chercheur = auth.currentChercheur;

    // ── Unauthenticated guard ──────────────────────────────────────────────
    if (chercheur == null) {
      return Scaffold(
        backgroundColor: _OceanColors.backgroundLight,
        body: Padding(
          padding: const EdgeInsets.all(32),
          child: Container(
            decoration: BoxDecoration(
              color: _OceanColors.warningLight,
              border: Border.all(color: _OceanColors.warningAmber),
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber,
                  color: _OceanColors.warningAmber,
                  size: 18,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Sign in required',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF92400E),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'You need to be signed in to access your profile.',
                      style: TextStyle(color: Color(0xFF92400E)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _OceanColors.backgroundLight,
      body: Column(
        children: [
          // ── Hero card ────────────────────────────────────────────────────
          _ProfileHeroCard(
            chercheur: chercheur,
            isEditing: false,
            onToggleEdit: () {},
          ),

          // ── Tab bar — Account only; other tabs are mocks ────────────────
          Container(
            color: _OceanColors.backgroundLight,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Container(
              decoration: BoxDecoration(
                color: _OceanColors.mutedBlue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: _OceanColors.primaryBlue,
                  borderRadius: BorderRadius.circular(6),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.white,
                unselectedLabelColor: _OceanColors.textSecondary,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: const TextStyle(fontSize: 13),
                tabs: const [
                  Tab(icon: Icon(Icons.settings, size: 16), text: 'Account'),
                ],
              ),
            ),
          ),

          // ── Tab views ────────────────────────────────────────────────────
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_AccountSettingsTab(chercheur: chercheur, lang: lang)],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  HERO CARD
// ─────────────────────────────────────────────────────────────────────────────
class _ProfileHeroCard extends StatelessWidget {
  final Chercheur chercheur;
  final bool isEditing;
  final VoidCallback onToggleEdit;
  const _ProfileHeroCard({
    required this.chercheur,
    required this.isEditing,
    required this.onToggleEdit,
  });

  @override
  Widget build(BuildContext context) {
    final name = chercheur.name.isNotEmpty ? chercheur.name : '—';
    final role = chercheur.researchArea.isNotEmpty
        ? chercheur.researchArea
        : 'Marine Researcher';
    final institution = chercheur.institution.isNotEmpty
        ? chercheur.institution
        : 'Research Institution';
    final initials = name[0].toUpperCase();

    return Card(
      margin: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: _OceanColors.mutedBlueDarker),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Banner
              Container(
                height: 128,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [_OceanColors.primaryBlue, _OceanColors.cyanAccent],
                  ),
                ),
              ),
              // Avatar (half outside banner)
              Positioned(
                bottom: -64,
                left: 24,
                child: Stack(
                  children: [
                    Container(
                      width: 128,
                      height: 128,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: Colors.white, width: 4),
                        boxShadow: const [
                          BoxShadow(blurRadius: 8, color: Color(0x26000000)),
                        ],
                      ),
                      child: CircleAvatar(
                        backgroundColor: _OceanColors.mutedBlue,
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: _OceanColors.primaryBlue,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    // Camera FAB
                    Positioned(
                      bottom: 4,
                      right: 4,
                      child: Semantics(
                        label: 'Change profile photo',
                        child: InkWell(
                          onTap: () =>
                              _showToast(context, 'Photo picker coming soon'),
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: _OceanColors.primaryBlue,
                            child: const Icon(
                              Icons.camera_alt,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // User info row
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: _OceanColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        role,
                        style: const TextStyle(
                          color: _OceanColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.business,
                            size: 16,
                            color: _OceanColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            institution,
                            style: const TextStyle(
                              color: _OceanColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          _MetaChip(
                            icon: Icons.mail,
                            label: chercheur.email,
                            trailing: const Icon(
                              Icons.check_circle,
                              size: 14,
                              color: _OceanColors.tealAccent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // Edit button
                ElevatedButton.icon(
                  onPressed: onToggleEdit,
                  icon: Icon(isEditing ? Icons.close : Icons.edit, size: 16),
                  label: Text(isEditing ? 'Cancel' : 'Edit Profile'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _OceanColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  ACCOUNT SETTINGS TAB (wired to backend)
// ─────────────────────────────────────────────────────────────────────────────
class _AccountSettingsTab extends StatefulWidget {
  final Chercheur chercheur;
  final LanguageProvider lang;
  const _AccountSettingsTab({required this.chercheur, required this.lang});

  @override
  State<_AccountSettingsTab> createState() => _AccountSettingsTabState();
}

class _AccountSettingsTabState extends State<_AccountSettingsTab> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _institutionCtrl;
  late final TextEditingController _roleCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.chercheur.name);
    _emailCtrl = TextEditingController(text: widget.chercheur.email);
    _institutionCtrl = TextEditingController(
      text: widget.chercheur.institution,
    );
    _roleCtrl = TextEditingController(text: widget.chercheur.researchArea);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _institutionCtrl.dispose();
    _roleCtrl.dispose();
    super.dispose();
  }

  // ── Save personal information ──────────────────────────────────────────────
  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      // Sends name, institution, research_area to PUT /users/profile
      final error = await auth.updateProfile(
        name: _nameCtrl.text.trim(),
        institution: _institutionCtrl.text.trim(),
        researchArea: _roleCtrl.text.trim(),
      );
      if (mounted) {
        if (error == null) {
          _showToast(context, 'Profile updated successfully!');
        } else {
          _showToast(context, 'Error: $error');
        }
      }
    } catch (e) {
      if (mounted) _showToast(context, 'Error updating profile: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Change password dialog ─────────────────────────────────────────────────
  Future<void> _showChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool showCurrent = false;
    bool showNew = false;
    bool showConfirm = false;
    bool saving = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            Future<void> submit() async {
              final current = currentCtrl.text.trim();
              final newPwd = newCtrl.text;
              final confirm = confirmCtrl.text;

              if (current.isEmpty || newPwd.isEmpty || confirm.isEmpty) {
                setDialogState(() => dialogError = 'All fields are required.');
                return;
              }
              if (newPwd.length < 8) {
                setDialogState(
                  () => dialogError =
                      'New password must be at least 8 characters.',
                );
                return;
              }
              if (newPwd != confirm) {
                setDialogState(
                  () => dialogError = 'New passwords do not match.',
                );
                return;
              }

              setDialogState(() {
                saving = true;
                dialogError = null;
              });
              try {
                final auth = Provider.of<AuthProvider>(
                  context, // ← outer context, not dialogCtx
                  listen: false,
                );
                // Calls PUT /users/profile/password
                final error = await auth.changePassword(
                  currentPassword: current,
                  newPassword: newPwd,
                );
                if (!dialogCtx.mounted) return;
                if (error == null) {
                  Navigator.of(dialogCtx).pop();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: Colors.white,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Password changed successfully!',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          backgroundColor: const Color(0xFF2E7D32),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          duration: const Duration(seconds: 3),
                          margin: const EdgeInsets.all(16),
                        ),
                      );
                    }
                  });
                } else {
                  setDialogState(() {
                    dialogError = error;
                    saving = false;
                  });
                }
              } catch (e) {
                if (dialogCtx.mounted) {
                  setDialogState(() {
                    dialogError = e.toString();
                    saving = false;
                  });
                }
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: const Text(
                'Change Password',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: _OceanColors.textPrimary,
                ),
              ),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (dialogError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _OceanColors.destructiveLight,
                          border: Border.all(
                            color: _OceanColors.destructiveRed,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: _OceanColors.destructiveRed,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                dialogError!,
                                style: const TextStyle(
                                  color: _OceanColors.destructiveRed,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _PasswordField(
                      label: 'Current Password',
                      controller: currentCtrl,
                      visible: showCurrent,
                      onToggle: () =>
                          setDialogState(() => showCurrent = !showCurrent),
                    ),
                    const SizedBox(height: 12),
                    _PasswordField(
                      label: 'New Password',
                      controller: newCtrl,
                      visible: showNew,
                      onToggle: () => setDialogState(() => showNew = !showNew),
                    ),
                    const SizedBox(height: 12),
                    _PasswordField(
                      label: 'Confirm New Password',
                      controller: confirmCtrl,
                      visible: showConfirm,
                      onToggle: () =>
                          setDialogState(() => showConfirm = !showConfirm),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving ? null : submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _OceanColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Update Password'),
                ),
              ],
            );
          },
        );
      },
    );

    currentCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 600;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: [
        // Personal Information
        _OceanCard(
          icon: Icons.person,
          title: 'Personal Information',
          child: Column(
            children: [
              isWide
                  ? Row(
                      children: [
                        Expanded(
                          child: _OceanFormField(
                            label: 'Full Name',
                            controller: _nameCtrl,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _OceanFormField(
                            label: 'Email',
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        _OceanFormField(
                          label: 'Full Name',
                          controller: _nameCtrl,
                        ),
                        const SizedBox(height: 16),
                        _OceanFormField(
                          label: 'Email',
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ],
                    ),
              const SizedBox(height: 16),
              isWide
                  ? Row(
                      children: [
                        Expanded(
                          child: _OceanFormField(
                            label: 'Institution',
                            controller: _institutionCtrl,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _OceanFormField(
                            label: 'Research Area / Title',
                            controller: _roleCtrl,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        _OceanFormField(
                          label: 'Institution',
                          controller: _institutionCtrl,
                        ),
                        const SizedBox(height: 16),
                        _OceanFormField(
                          label: 'Research Area / Title',
                          controller: _roleCtrl,
                        ),
                      ],
                    ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _OceanColors.primaryBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(200, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save Changes'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Security
        _OceanCard(
          icon: Icons.shield,
          title: 'Security',
          child: Column(
            children: [
              _SecuritySettingsRow(
                title: 'Password',
                subtitle: '••••••••',
                actionLabel: 'Change',
                onTap: _showChangePasswordDialog,
              ),
              Divider(height: 1, color: _OceanColors.mutedBlue),
              _SecuritySettingsRow(
                title: 'Two-Factor Authentication',
                subtitle: 'Disabled',
                actionLabel: 'Enable',
                onTap: () => _showToast(context, 'Not available in prototype'),
              ),
              Divider(height: 1, color: _OceanColors.mutedBlue),
              _SecuritySettingsRow(
                title: 'Active Sessions',
                subtitle: '1 device',
                actionLabel: 'Manage',
                onTap: () => _showToast(context, 'Not available in prototype'),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _OceanColors.mutedBlue,
                  border: Border.all(color: _OceanColors.primaryBlue),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: const [
                    Icon(
                      Icons.check_circle,
                      color: _OceanColors.primaryBlue,
                      size: 16,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Your account is secured',
                      style: TextStyle(color: _OceanColors.textPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  PASSWORD FIELD (used inside change-password dialog)
// ─────────────────────────────────────────────────────────────────────────────
class _PasswordField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool visible;
  final VoidCallback onToggle;

  const _PasswordField({
    required this.label,
    required this.controller,
    required this.visible,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: _OceanColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: !visible,
          maxLines: 1,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.all(12),
            suffixIcon: IconButton(
              icon: Icon(
                visible ? Icons.visibility_off : Icons.visibility,
                size: 18,
                color: _OceanColors.textSecondary,
              ),
              onPressed: onToggle,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _OceanColors.mutedBlueDarker),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _OceanColors.mutedBlueDarker),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: _OceanColors.primaryBlue,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SECURITY SETTINGS ROW
// ─────────────────────────────────────────────────────────────────────────────
class _SecuritySettingsRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onTap;
  const _SecuritySettingsRow({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  color: _OceanColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: _OceanColors.textSecondary,
                ),
              ),
            ],
          ),
          OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: _OceanColors.mutedBlueDarker),
              foregroundColor: _OceanColors.textSecondary,
              minimumSize: const Size(80, 36),
            ),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  HELPERS
// ─────────────────────────────────────────────────────────────────────────────
void _showToast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg, style: const TextStyle(fontSize: 13)),
      backgroundColor: _OceanColors.primaryBlue,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      duration: const Duration(seconds: 2),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
//  SHARED UI COMPONENTS
// ─────────────────────────────────────────────────────────────────────────────

/// Section card with icon + title
class _OceanCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;
  const _OceanCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _OceanColors.surfaceWhite,
        border: Border.all(color: _OceanColors.mutedBlueDarker),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: _OceanColors.primaryBlue),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: _OceanColors.textPrimary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Ocean-styled text form field
class _OceanFormField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  const _OceanFormField({
    required this.label,
    required this.controller,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: _OceanColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: 1,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _OceanColors.mutedBlueDarker),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _OceanColors.mutedBlueDarker),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: _OceanColors.primaryBlue,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Meta chip: icon + label (+ optional trailing widget)
class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? trailing;
  const _MetaChip({required this.icon, required this.label, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: _OceanColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: _OceanColors.textSecondary,
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 4), trailing!],
      ],
    );
  }
}