import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/photo_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../l10n/tr.dart';
import '../widgets/common.dart';
import 'login_screen.dart' show validatePhone;

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AppState _state = AppScope.read(context);
  late final _name = TextEditingController(text: _state.user?.name);
  late final _phone = TextEditingController(text: _state.user?.phone);
  late final _email = TextEditingController(text: _state.user?.email);
  late String? _avatar = _state.user?.avatarPath;
  String? _pickedAvatar;
  bool _saved = false;

  @override
  void dispose() {
    // Clean up a picked photo that was never saved.
    final picked = _pickedAvatar;
    if (!_saved && picked != null) PhotoService.delete(picked);
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.photo_camera_outlined,
                color: tintOr(Icons.photo_camera_outlined, ZColors.muted),
              ),
              title: Text(tr('Take a picture')),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: Icon(
                Icons.photo_library_outlined,
                color: tintOr(Icons.photo_library_outlined, ZColors.muted),
              ),
              title: Text(tr('Choose from gallery')),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            if (_avatar != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: Text(
                  tr('Remove photo'),
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (source == null) return;
    if (source == 'remove') {
      setState(() => _avatar = null);
      return;
    }
    try {
      final path = source == 'camera'
          ? await PhotoService.takePhoto()
          : (await PhotoService.pickFromGallery(limit: 1)).firstOrNull;
      if (path == null || !mounted) return;
      final previous = _pickedAvatar;
      if (previous != null) PhotoService.delete(previous);
      setState(() => _avatar = _pickedAvatar = path);
    } on Exception catch (e) {
      if (mounted) {
        showSnack(context, tr('Could not get photo: {error}', {'error': e}));
      }
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final old = _state.user?.avatarPath;
    if (old != null && old != _avatar) PhotoService.delete(old);
    final inReview = _state.updateProfile(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      avatarPath: _avatar,
    );
    _saved = true;
    showSnack(
      context,
      inReview
          ? tr('Saved. New name or phone shows after ZYN team approval.')
          : tr('Profile saved'),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Edit profile'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: GestureDetector(
                onTap: _changePhoto,
                child: Stack(
                  children: [
                    UserAvatar(
                      name: _name.text,
                      photoPath: _avatar,
                      radius: 52,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: ZColors.teal,
                        child: Icon(
                          Icons.camera_alt,
                          size: 16,
                          color: ZColors.brand,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: tr('Name *')),
              onChanged: (_) => setState(() {}),
              validator: (v) => (v ?? '').trim().length < 2
                  ? tr('Please enter your name')
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: tr('Phone number'),
                prefixText: '+91  ',
                counterText: '',
              ),
              validator: validatePhone,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: tr('Email')),
              validator: (v) {
                v = (v ?? '').trim();
                if (v.isEmpty) return null;
                return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)
                    ? null
                    : tr('Enter a valid email');
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FilledButton(onPressed: _save, child: Text(tr('Save'))),
        ),
      ),
    );
  }
}
