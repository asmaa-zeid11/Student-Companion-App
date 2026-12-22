import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_model.dart';
import '../services/avatar_codec.dart';
import '../providers/auth_provider.dart';
import '../services/photo_picker_stub.dart'
    if (dart.library.js_interop) '../services/photo_picker_web.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.pickPhoto = choosePhoto});

  final Future<Uint8List?> Function() pickPhoto;

  // Scope the preview to this route so leaving it drops the local session.
  static MaterialPageRoute<String> preview(UserModel student) {
    return MaterialPageRoute<String>(
      builder: (_) => ChangeNotifierProvider(
        create: (_) => AuthProvider.preview(student),
        child: const ProfileScreen(),
      ),
    );
  }

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  bool _editing = false;
  bool _loading = false;
  Uint8List? _draftPhoto;
  bool _removePhoto = false, _migratePhoto = false;
  String? _photoError, _saveError;
  String _name = '';
  String _department = '';
  String _level = '';

  void _edit() {
    setState(() {
      _removePhoto = _migratePhoto = false;
      _draftPhoto = context.read<AuthProvider>().photo;
      _photoError = null;
      _editing = true;
      _saveError = null;
    });
  }

  Future<void> _choose() async {
    setState(() {
      _loading = true;
      _photoError = null;
    });
    try {
      final bytes = await widget.pickPhoto();
      if (!mounted || bytes == null) return;
      final live = context.read<AuthProvider>().live;
      final thumbnail = await AvatarCodec.thumbnail(bytes);
      if (mounted) {
        setState(() {
          _removePhoto = _migratePhoto = false;
          _draftPhoto = live ? thumbnail : bytes;
          _saveError = null;
        });
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _photoError = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _photoError = 'Cannot open this image. Try another JPG or PNG.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_loading || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _form.currentState!.save();
    final auth = context.read<AuthProvider>();
    final before = auth.user!;
    final changed =
        before.level != _level.trim() ||
        before.name != _name.trim() ||
        before.department != _department.trim();
    if (!changed &&
        !_removePhoto &&
        !_migratePhoto &&
        listEquals(_draftPhoto, auth.photo)) {
      setState(
        () => _saveError = 'No changes to save. Current level: ${before.level}',
      );
      return;
    }
    setState(() {
      _loading = true;
      _saveError = null;
    });
    final saved = await auth.updateProfile(
      name: _name,
      department: _department,
      level: _level,
      photo: _draftPhoto,
      removePhoto: _removePhoto,
      migratePhoto: _migratePhoto,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (!saved || auth.user == null) {
      setState(
        () => _saveError = [
          auth.error ?? 'Please retry.',
          ?auth.cleanupWarning,
        ].join(' '),
      );
      return;
    }
    setState(() {
      _editing = false;
      _draftPhoto = null;
    });
    final message =
        auth.cleanupWarning ??
        (!auth.live
            ? 'Changes saved for this preview.'
            : changed
            ? 'Confirmed by Firestore: ${auth.user!.level}'
            : auth.remotePhoto == null
            ? 'Photo removed.'
            : 'Photo saved to Firebase Storage.');
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signOut() async {
    final auth = context.read<AuthProvider>();
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Sign out?'),
        content: Text(
          auth.live
              ? 'Your saved profile and photo will be here when you sign back in.'
              : 'Your preview details and photo will be cleared.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (!mounted || leave != true) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    final ok = await auth.signOut();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(auth.error ?? 'Please retry.')));
    } else if (!auth.live) {
      Navigator.pop(context);
    }
  }

  Widget _field(
    String label,
    String value,
    IconData icon,
    FormFieldSetter<String> save,
  ) {
    return TextFormField(
      readOnly: _loading,
      onChanged: (_) {
        if (_saveError != null) setState(() => _saveError = null);
      },
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        errorMaxLines: 2,
      ),
      textInputAction: TextInputAction.next,
      validator: (v) => AuthProvider.validateText(
        v,
        limit: label == 'Academic level' ? 50 : 120,
      ),
      onSaved: save,
    );
  }

  Widget _detail(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF6C63FF)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Color(0xFF6B7190), fontSize: 13),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (user == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    final photo = _editing ? _draftPhoto : auth.photo;
    final remote = _editing && _removePhoto ? null : auth.remotePhoto;
    final hasPhoto = photo != null || remote != null;
    final placeholder = Icon(
      Icons.person_outline,
      size: 50,
      color: const Color(0xFF6C63FF),
    );
    const gap = SizedBox(height: 16);
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                color: Colors.white,
                elevation: 0,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: Color(0xFFE0F2FE)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.school_outlined, color: const Color(0xFF6C63FF)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Student Companion',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF6C63FF),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: CircleAvatar(
                          radius: 46,
                          backgroundColor: const Color(0xFFE0F2FE),
                          child: !hasPhoto
                              ? placeholder
                              : ClipOval(
                                  child: photo == null
                                      ? Image.network(
                                          remote!,
                                          width: 92,
                                          height: 92,
                                          fit: BoxFit.cover,
                                          webHtmlElementStrategy:
                                              WebHtmlElementStrategy.fallback,
                                          errorBuilder: (_, _, _) => Tooltip(
                                            message: 'Photo unavailable',
                                            child: placeholder,
                                          ),
                                        )
                                      : Image.memory(
                                          photo,
                                          key: const Key('avatarPhoto'),
                                          width: 92,
                                          height: 92,
                                          fit: BoxFit.cover,
                                          cacheWidth: 180,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.person_outline,
                                            size: 50,
                                          ),
                                        ),
                                ),
                        ),
                      ),
                      if (_editing) ...[
                        Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: _loading ? null : _choose,
                              icon: const Icon(Icons.add_a_photo_outlined),
                              label: Text(
                                hasPhoto ? 'Change photo' : 'Choose photo',
                              ),
                            ),
                            if (hasPhoto)
                              TextButton(
                                onPressed: _loading
                                    ? null
                                    : () => setState(() {
                                        _draftPhoto = null;
                                        _removePhoto = true;
                                        _migratePhoto = false;
                                        _photoError = null;
                                      }),
                                child: const Text('Remove'),
                              ),
                          ],
                        ),
                        if (auth.live &&
                            auth.photo != null &&
                            listEquals(auth.photo, _draftPhoto))
                          CheckboxListTile(
                            value: _migratePhoto,
                            onChanged: _loading
                                ? null
                                : (v) => setState(() {
                                    _migratePhoto = v ?? false;
                                    _saveError = null;
                                  }),
                            title: const Text(
                              'Move existing photo to Firebase Storage',
                            ),
                            subtitle: const Text(
                              'Select this option and save to migrate your current photo.',
                            ),
                          ),
                        if (_loading) const LinearProgressIndicator(),
                        if (auth.live)
                          const Text(
                            'JPG or PNG up to 5 MB. Cropped to a square.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7190),
                            ),
                          ),
                        if (_photoError != null)
                          Text(
                            _photoError!,
                            style: TextStyle(color: colors.error),
                          ),
                      ],
                      gap,
                      Text(
                        _editing ? 'Edit profile' : user.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 25,
                          height: 1.2,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF232946),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        user.email,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF6B7190)),
                      ),
                      const SizedBox(height: 24),
                      if (_editing) ...[
                        Form(
                          key: _form,
                          child: Column(
                            children: [
                              _field(
                                'Full name',
                                user.name,
                                Icons.person_outline,
                                (v) => _name = v!,
                              ),
                              gap,
                              _field(
                                'Department',
                                user.department,
                                Icons.apartment_outlined,
                                (v) => _department = v!,
                              ),
                              gap,
                              _field(
                                'Academic level',
                                user.level,
                                Icons.school_outlined,
                                (v) => _level = v!,
                              ),
                            ],
                          ),
                        ),
                        gap,
                        if (_saveError != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              _saveError!,
                              style: TextStyle(color: colors.error),
                            ),
                          ),
                        FilledButton(
                          onPressed: _loading ? null : _save,
                          child: Text(
                            _loading ? 'Please wait...' : 'Save changes',
                          ),
                        ),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () => setState(() {
                                  _draftPhoto = null;
                                  _editing = false;
                                }),
                          child: const Text('Cancel'),
                        ),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              _detail(
                                'Department',
                                user.department,
                                Icons.apartment_outlined,
                              ),
                              const Divider(height: 28),
                              _detail(
                                'Academic level',
                                user.level,
                                Icons.school_outlined,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: auth.busy ? null : _edit,
                          label: const Text('Edit profile'),
                        ),
                        const SizedBox(height: 6),
                        TextButton.icon(
                          icon: const Icon(Icons.logout),
                          onPressed: auth.busy ? null : _signOut,
                          label: const Text('Sign out'),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        auth.live
                            ? 'New photos go to Firebase Storage. Your profile stores the link in Firestore.'
                            : 'Preview only. Changes last until you leave or refresh.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF6B7190),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}