import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/app_user.dart';
import '../../services/user_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import 'add_user_screen.dart'; 

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({Key? key}) : super(key: key);

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final UserService _service = UserService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String? _statusFilter;
  String? _roleFilter;
  bool _showDeleted = false;

  static const List<String> _statuts = ['Actifs', 'Bloqués'];
  static const List<String> _roles = ['client', 'admin'];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AppUser> _applyFilters(List<AppUser> all) {
    Iterable<AppUser> result = all;

    if (!_showDeleted) {
      result = result.where((u) => !u.isDeleted);
    }

    if (_statusFilter == 'Actifs') {
      result = result.where((u) => !u.isBlocked);
    } else if (_statusFilter == 'Bloqués') {
      result = result.where((u) => u.isBlocked);
    }

    if (_roleFilter != null) {
      result = result.where((u) => u.role == _roleFilter);
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      result = result.where((u) =>
          u.name.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          (u.phone?.toLowerCase().contains(q) ?? false));
    }

    return result.toList();
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return const Color(0xFF946990);
      case 'client':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getRoleEmoji(String role) {
    switch (role) {
      case 'admin':
        return '';
      case 'client':
        return '';
      default:
        return '';
    }
  }

  String _getStatusEmoji(String status) {
    switch (status) {
      case 'Actifs':
        return '';
      case 'Bloqués':
        return '';
      default:
        return '';
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'Actifs':
        return 'status_active_users'.tr();
      case 'Bloqués':
        return 'status_blocked_users'.tr();
      default:
        return status;
    }
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'client':
        return 'role_client'.tr();
      case 'admin':
        return 'role_admin'.tr();
      default:
        return role;
    }
  }

  Future<void> _generatePdfAllUsers(List<AppUser> users) async {
    _showGeneratingDialog();
    try {
      final pdfPath = await _service.generateUsersPdf(users);
      
      if (!mounted) return;
      Navigator.pop(context);
      
      _showPdfResultDialog(pdfPath);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('pdf_generation_error'.tr()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showGeneratingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 150,
              height: 150,
              child: Lottie.asset(
                'assets/animation/pdf-animation.json',
                repeat: true,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'generating_pdf'.tr(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showPdfResultDialog(String pdfPath) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('pdf_generated_success'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green.shade700, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'pdf_ready'.tr(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade700,
                          ),
                        ),
                        Text(
                          _getFileName(pdfPath),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.green.shade600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'choose_action'.tr(),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('cancel'.tr()),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _openPdf(pdfPath);
            },
            icon: const Icon(Icons.visibility),
            label: Text('view_pdf'.tr()),
            style: TextButton.styleFrom(
              foregroundColor: _blueSonelgaz,
            ),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _downloadPdf(pdfPath);
            },
            icon: const Icon(Icons.download),
            label: Text('download_pdf'.tr()),
            style: TextButton.styleFrom(
              foregroundColor: Colors.deepOrange,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPdf(String pdfPath) async {
    try {
      await OpenFile.open(pdfPath);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('pdf_open_error'.tr()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _downloadPdf(String pdfPath) async {
    try {
      final result = await Share.shareXFiles(
        [XFile(pdfPath)],
        text: 'pdf_share_text'.tr(),
      );
      
      if (mounted && result.status == ShareResultStatus.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('pdf_shared_success'.tr()),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('pdf_download_error'.tr()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _getFileName(String path) {
    return path.split('/').last;
  }

  void _goToAddUser() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddUserScreen(),
      ),
    ).then((_) {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('users_title'.tr()),
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'back'.tr(),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'add_user'.tr(),
            onPressed: _goToAddUser,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: StreamBuilder<List<AppUser>>(
          stream: _service.getAllUsersStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(_blueSonelgaz),
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline,
                          size: 64, color: Colors.red.shade300),
                      const SizedBox(height: 16),
                      Text(
                        'load_error_users'.tr(),
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final all = snapshot.data ?? [];
            final filtered = _applyFilters(all);

            return Column(
              children: [
                if (_showDeleted)
                  Container(
                    width: double.infinity,
                    color: Colors.red.shade50,
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    child: Text(
                      'showing_deleted_users_banner'.tr(),
                      style:
                          TextStyle(fontSize: 12, color: Colors.red.shade700),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'search_hint_users'.tr(),
                      prefixIcon:
                          const Icon(Icons.search_outlined, color: _blueSonelgaz),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: Colors.grey.shade300, width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: _blueSonelgaz, width: 2),
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear,
                                  color: _blueSonelgaz),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                    onChanged: (value) {
                      setState(() {});
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildStatusFilter(),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildRoleFilter(),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _generatePdfAllUsers(filtered),
                      icon: const Icon(Icons.picture_as_pdf),
                      label: Text('generate_pdf_all_users'.tr()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
        SizedBox(
          width: 200,
          height: 200,
          child: Lottie.asset(
            'assets/animation/empty.json',
            repeat: true,
            reverse: false,
          ),
        ),
        
      ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildUserCard(filtered[index]),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatusFilter() {
    final selectedValue = _statusFilter ?? '';

    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          style: _styleSegmentedButton(),
          segments: [
            ButtonSegment(
              value: '',
              label: _buildSegmentLabel('', 'all_m'.tr(), selectedValue == ''),
            ),
            ..._statuts.map((status) {
              return ButtonSegment(
                value: status,
                label: _buildSegmentLabel(
                  '',
                  _statusLabel(status),
                  selectedValue == status,
                ),
              );
            }),
          ],
          selected: {selectedValue},
          onSelectionChanged: (Set<String> newSelection) {
            setState(() {
              final value = newSelection.first;
              _statusFilter = value.isEmpty ? null : value;
            });
          },
        ),
      ),
    );
  }

  Widget _buildRoleFilter() {
    final selectedValue = _roleFilter ?? '';

    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          style: _styleSegmentedButton(),
          segments: [
            ButtonSegment(
              value: '',
              label: _buildSegmentLabel('', 'role_all'.tr(), selectedValue == ''),
            ),
            ..._roles.map((role) {
              return ButtonSegment(
                value: role,
                label: _buildSegmentLabel(
                  '',
                  _roleLabel(role),
                  selectedValue == role,
                ),
              );
            }),
          ],
          selected: {selectedValue},
          onSelectionChanged: (Set<String> newSelection) {
            setState(() {
              final value = newSelection.first;
              _roleFilter = value.isEmpty ? null : value;
            });
          },
        ),
      ),
    );
  }

  ButtonStyle _styleSegmentedButton() {
    return ButtonStyle(
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      backgroundColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? _lightBlueBg
            : Colors.white,
      ),
      side: WidgetStateProperty.resolveWith<BorderSide?>(
        (states) => states.contains(WidgetState.selected)
            ? const BorderSide(color: _blueSonelgaz, width: 1.5)
            : BorderSide(color: Colors.grey.shade300),
      ),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      foregroundColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => states.contains(WidgetState.selected)
            ? _blueSonelgaz
            : Colors.grey,
      ),
      overlayColor: WidgetStateProperty.all(
        _blueSonelgaz.withValues(alpha: 0.08),
      ),
    );
  }

  Widget _buildSegmentLabel(String? emoji, String text, bool isSelected) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (emoji != null && emoji.isNotEmpty) ...[
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
        ],
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildUserCard(AppUser user) {
    final roleColor = _getRoleColor(user.role);

    return GestureDetector(
      onTap: () => _openUserDetail(user),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: user.isDeleted ? Colors.grey.shade300 : Colors.grey.shade200,
            width: 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                user.name.isEmpty ? 'no_name'.tr() : user.name,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: user.isDeleted
                                      ? Colors.grey
                                      : _blueSonelgaz,
                                  fontStyle:
                                      user.isDeleted ? FontStyle.italic : null,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (user.isBlocked && !user.isDeleted) ...[
                              const SizedBox(width: 6),
                              Icon(Icons.lock,
                                  size: 14, color: Colors.red.shade400),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: roleColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: roleColor.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      _roleLabel(user.role),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: roleColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (user.phone?.isNotEmpty == true)
                Text(
                  user.phone!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    user.displayCreatedAt,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (user.isDeleted)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: Colors.red.shade200, width: 1),
                      ),
                      child: Text(
                        'deleted_tag'.tr(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.red.shade700,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openUserDetail(AppUser user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _UserDetailSheet(
        user: user,
        service: _service,
        blueSonelgaz: _blueSonelgaz,
        getRoleColor: _getRoleColor,
        getRoleEmoji: _getRoleEmoji,
        getRoleLabel: _roleLabel,
      ),
    );
  }
}

class _UserDetailSheet extends StatefulWidget {
  final AppUser user;
  final UserService service;
  final Color blueSonelgaz;
  final Color Function(String) getRoleColor;
  final String Function(String) getRoleEmoji;
  final String Function(String) getRoleLabel;

  const _UserDetailSheet({
    required this.user,
    required this.service,
    required this.blueSonelgaz,
    required this.getRoleColor,
    required this.getRoleEmoji,
    required this.getRoleLabel,
  });

  @override
  State<_UserDetailSheet> createState() => _UserDetailSheetState();
}

class _UserDetailSheetState extends State<_UserDetailSheet> {
  late String _selectedRole;
  bool _saving = false;

  static const List<String> _roles = ['client', 'admin'];

  bool get _isDeleted => widget.user.isDeleted;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.user.role;
  }

  Future<void> _saveRole() async {
    if (_selectedRole == widget.user.role) {
      Navigator.pop(context);
      return;
    }
    setState(() => _saving = true);
    final ok =
        await widget.service.updateRole(widget.user.userId, _selectedRole);
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(ok ? 'update_success_users'.tr() : 'update_failure_users'.tr()),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
    if (ok) Navigator.pop(context);
  }

  Future<void> _toggleBlock() async {
    final newValue = !widget.user.isBlocked;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(newValue
            ? 'block_dialog_title'.tr()
            : 'unblock_dialog_title'.tr()),
        content: Text(newValue
            ? 'block_dialog_content'.tr()
            : 'unblock_dialog_content'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr(),
                style: TextStyle(color: widget.blueSonelgaz)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              newValue ? 'block'.tr() : 'unblock'.tr(),
              style: TextStyle(color: newValue ? Colors.red : Colors.green),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _saving = true);
    final ok =
        await widget.service.toggleBlock(widget.user.userId, newValue);
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? (newValue
                ? 'user_blocked_success'.tr()
                : 'user_unblocked_success'.tr())
            : 'update_failure_users'.tr()),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
    if (ok) Navigator.pop(context);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('remove_user_dialog_title'.tr()),
        content: Text('remove_user_dialog_content'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr(),
                style: TextStyle(color: widget.blueSonelgaz)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                Text('remove'.tr(), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _saving = true);
    final ok = await widget.service.softDelete(widget.user.userId);
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'remove_success_users'.tr()
            : 'remove_failure_users'.tr()),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
    if (ok) Navigator.pop(context);
  }

  Future<void> _restore() async {
    setState(() => _saving = true);
    final ok = await widget.service.restore(widget.user.userId);
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'restore_success_users'.tr()
            : 'restore_failure_users'.tr()),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
    if (ok) Navigator.pop(context);
  }

  Future<void> _generatePdfForUser() async {
    _showGeneratingDialog();
    try {
      final pdfPath = await widget.service.generateDetailedUserPdf(widget.user);

      if (!mounted) return;
      Navigator.pop(context);

      _showPdfResultDialog(pdfPath);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('pdf_generation_error'.tr()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showGeneratingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 150,
              height: 150,
              child: Lottie.asset(
                'assets/animation/pdf-animation.json',
                repeat: true,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'generating_pdf'.tr(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showPdfResultDialog(String pdfPath) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('pdf_generated_success'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle,
                      color: Colors.green.shade700, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'pdf_ready'.tr(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade700,
                          ),
                        ),
                        Text(
                          _getFileName(pdfPath),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.green.shade600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'choose_action'.tr(),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('cancel'.tr()),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _openPdf(pdfPath);
            },
            icon: const Icon(Icons.visibility),
            label: Text('view_pdf'.tr()),
            style: TextButton.styleFrom(
              foregroundColor: widget.blueSonelgaz,
            ),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _downloadPdf(pdfPath);
            },
            icon: const Icon(Icons.download),
            label: Text('download_pdf'.tr()),
            style: TextButton.styleFrom(
              foregroundColor: Colors.deepOrange,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPdf(String pdfPath) async {
    try {
      await OpenFile.open(pdfPath);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('pdf_open_error'.tr()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _downloadPdf(String pdfPath) async {
    try {
      final result = await Share.shareXFiles(
        [XFile(pdfPath)],
        text: 'pdf_share_text'.tr(),
      );

      if (mounted && result.status == ShareResultStatus.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('pdf_shared_success'.tr()),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('pdf_download_error'.tr()),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _getFileName(String path) {
    return path.split('/').last;
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: widget.blueSonelgaz),
          const SizedBox(width: 10),
          Text(
            '$label , ',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.grey.shade300,
                    backgroundImage: (u.profilePicture != null &&
                            u.profilePicture!.isNotEmpty)
                        ? NetworkImage(u.profilePicture!)
                        : null,
                    child: (u.profilePicture == null ||
                            u.profilePicture!.isEmpty)
                        ? Text(
                            u.name.isNotEmpty ? u.name[0].toUpperCase() : '?',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.name.isEmpty ? 'no_name'.tr() : u.name,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: widget.blueSonelgaz,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          u.email,
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey.shade600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_isDeleted) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 18, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'deleted_user_notice'.tr(),
                          style:
                              TextStyle(fontSize: 12, color: Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(height: 32),
              Text(
                'user_info_label'.tr(),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              _infoRow(Icons.phone, 'phone_label'.tr(),
                  u.phone?.isNotEmpty == true ? u.phone! : '-'),
              _infoRow(
                  Icons.location_on_outlined,
                  'address_label'.tr(),
                  u.address?.isNotEmpty == true ? u.address! : '-'),
              _infoRow(
                  Icons.login,
                  'signup_method_label'.tr(),
                  u.signupMethod?.isNotEmpty == true ? u.signupMethod! : '-'),
              _infoRow(Icons.calendar_today, 'created_at_label'.tr(),
                  u.displayCreatedAt),
              _infoRow(Icons.access_time, 'last_login_label'.tr(),
                  u.displayLastLogin),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _statusPill(
                    u.emailVerified,
                    'email_verified_label'.tr(),
                    'email_not_verified_label'.tr(),
                  ),
                  _statusPill(
                    u.isVerified,
                    'account_verified_label'.tr(),
                    'account_not_verified_label'.tr(),
                  ),
                ],
              ),
              const Divider(height: 32),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _roles.map((r) {
                  final isSelected = _selectedRole == r;
                  final color = widget.getRoleColor(r);
                  return ChoiceChip(
                    label: Text(widget.getRoleLabel(r)),
                    selected: isSelected,
                    onSelected:
                        _isDeleted ? null : (_) => setState(() => _selectedRole = r),
                    selectedColor: color,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                    side: BorderSide(
                        color: isSelected ? color : Colors.grey.shade300),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Text(
                'connection_requests'.tr(),
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _getConnectionRequests(u.userId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: SizedBox(
                        height: 30,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }

                  final requests = snapshot.data ?? [];
                  if (requests.isEmpty) {
                    return Text(
                      'no_connection_requests'.tr(),
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    );
                  }

                  return Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: requests.length,
                      itemBuilder: (context, index) {
                        final req = requests[index];
                        return Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Icon(Icons.flash_on,
                                  size: 16, color: widget.blueSonelgaz),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${req['serviceType'] ?? '-'} , ${req['fullName'] ?? 'Inconnu'}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      req['status'] ?? 'Dossier reçu',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                req['createdAt'] ?? '-',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              Text(
                'complaints_label'.tr(),
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _getComplaints(u.userId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: SizedBox(
                        height: 30,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  }

                  final complaints = snapshot.data ?? [];
                  if (complaints.isEmpty) {
                    return Text(
                      'no_complaints'.tr(),
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    );
                  }

                  return Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.red.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: complaints.length,
                      itemBuilder: (context, index) {
                        final complaint = complaints[index];
                        return Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.warning_amber,
                                      size: 16, color: Colors.orange),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          complaint['subject'] ?? 'Sans titre',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          complaint['category'] ?? '-',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey.shade500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: Colors.orange.shade200,
                                          width: 1),
                                    ),
                                    child: Text(
                                      complaint['status'] ?? 'Attente',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                complaint['description'] ?? '-',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade700,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                complaint['createdAt'] ?? '-',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              if (!_isDeleted) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _saveRole,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.blueSonelgaz,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                    Colors.white)),
                          )
                        : Text('save'.tr()),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _generatePdfForUser,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: Text('generate_pdf_user'.tr()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _toggleBlock,
                    icon: Icon(
                      u.isBlocked ? Icons.lock_open : Icons.lock_outline,
                      color: u.isBlocked ? Colors.green : Colors.orange,
                    ),
                    label: Text(
                      u.isBlocked
                          ? 'unblock_user_action'.tr()
                          : 'block_user_action'.tr(),
                      style: TextStyle(
                          color:
                              u.isBlocked ? Colors.green : Colors.orange),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                          color:
                              u.isBlocked ? Colors.green : Colors.orange),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _confirmDelete,
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    label: Text('remove_user_action'.tr(),
                        style: const TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ] else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _restore,
                    icon: const Icon(Icons.restore, color: Colors.white),
                    label: Text(_saving ? '...' : 'restore_user'.tr()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _getConnectionRequests(
      String userId) async {
    try {
      print('Cherchant connection_requests pour userId: $userId');
      
      final snapshot = await FirebaseFirestore.instance
          .collection('connection_requests')
          .where('userId', isEqualTo: userId)
          .get();

      print('Trouvé ${snapshot.docs.length} demandes de connexion');

      if (snapshot.docs.isEmpty) {
        print('Aucun document trouvé pour userId: $userId');
        return [];
      }

      return snapshot.docs.map((doc) {
        final data = doc.data();
        print('Document: ${doc.id}, Data: $data');
        return {
          'id': doc.id,
          'userId': data['userId'],
          'fullName': data['fullName'] ?? 'Inconnu',
          'serviceType': data['serviceType'] ?? '-',
          'status': data['status'] ?? 'Dossier reçu',
          'createdAt': data['createdAt'] != null
              ? DateFormat('dd/MM/yyyy')
                  .format((data['createdAt'] as Timestamp).toDate())
              : '-',
        };
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des demandes de connexion: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _getComplaints(String userId) async {
    try {
      print('Cherchant complaints pour userId: $userId');
      
      final snapshot = await FirebaseFirestore.instance
          .collection('reclamations')
          .where('userId', isEqualTo: userId)
          .get();

      print('Trouvé ${snapshot.docs.length} réclamations');

      if (snapshot.docs.isEmpty) {
        print('Aucun document trouvé pour userId: $userId');
        return [];
      }

      return snapshot.docs.map((doc) {
        final data = doc.data();
        print('Document: ${doc.id}, Data: $data');
        return {
          'id': doc.id,
          'subject': data['subject'] ?? 'Sans titre',
          'description': data['description'] ?? '-',
          'category': data['category'] ?? '-',
          'status': data['status'] ?? 'Attente',
          'createdAt': data['createdAt'] != null
              ? DateFormat('dd/MM/yyyy')
                  .format((data['createdAt'] as Timestamp).toDate())
              : '-',
        };
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des réclamations: $e');
      return [];
    }
  }

  Widget _statusPill(bool value, String trueLabel, String falseLabel) {
    final color = value ? Colors.green : Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(value ? Icons.check_circle : Icons.cancel,
              size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            value ? trueLabel : falseLabel,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}