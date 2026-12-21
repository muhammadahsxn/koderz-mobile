/// Name, picture and logout, like profile.html of the website.
library;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config/tones.dart';
import '../config/theme.dart';
import '../models/profile.dart';
import '../navigation.dart';
import '../services/api_client.dart';
import '../state/auth_controller.dart';
import '../utils/format.dart';
import '../utils/picture.dart';
import '../widgets/app_button.dart';
import '../widgets/app_page.dart';
import '../widgets/cards.dart';
import '../widgets/form.dart';
import '../widgets/user_avatar.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final profile = auth.profile;
    final error = auth.profileError;
    return AppPage(
      active: AppTab.profile,
      children: [
        const PageHead('My profile'),
        if (error != null) ...[
          ErrorAlert(error),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              'Try again',
              kind: ButtonKind.outline,
              small: true,
              onPressed: auth.loadProfile,
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (profile != null) ...[
          _PictureCard(profile),
          const SizedBox(height: 14),
          // The key fills the form again when the profile arrives.
          _NameForm(profile, key: ValueKey(profile.createdAt)),
        ],
      ],
    );
  }
}

class _PictureCard extends StatefulWidget {
  const _PictureCard(this.profile);

  final Profile profile;

  @override
  State<_PictureCard> createState() => _PictureCardState();
}

class _PictureCardState extends State<_PictureCard> {
  bool _isBusy = false;
  FormMessage? _message;

  Future<void> _change(
    String busyText,
    String doneText,
    Future<Profile> Function() send,
  ) async {
    final auth = context.read<AuthController>();
    setState(() {
      _isBusy = true;
      _message = FormMessage(busyText);
    });
    FormMessage result;
    try {
      auth.updateProfile(await send());
      result = FormMessage(doneText);
    } on ApiException catch (error) {
      result = FormMessage.error(error.message);
    } catch (error) {
      debugPrint('The picture could not be changed: $error');
      result = const FormMessage.error(
        'This picture could not be used. Try another one.',
      );
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _message = result;
    });
  }

  Future<void> _upload() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null || !mounted) return;
    final profiles = context.read<AuthController>().profiles;
    await _change('Uploading...', 'Profile picture saved.', () async {
      final picture = await makeProfilePicture(await file.readAsBytes());
      if (picture == null) {
        throw const ApiException(
          "This file can't be opened as a picture. Try a JPG or PNG.",
        );
      }
      return profiles.savePicture(picture);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final createdAt = profile.createdAt;
    final message = _message;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Tone.css.color,
        borderRadius: BorderRadius.circular(AppRadius.normal),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 14,
        children: [
          UserAvatar(profile: profile, size: 132, background: AppColors.white),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(
                'Upload picture',
                small: true,
                onPressed: _isBusy ? null : _upload,
              ),
              if ((profile.avatarUrl ?? '').isNotEmpty)
                AppButton(
                  'Remove',
                  kind: ButtonKind.outline,
                  small: true,
                  onPressed: _isBusy
                      ? null
                      : () => _change(
                          'Removing...',
                          'Profile picture removed.',
                          context.read<AuthController>().profiles.removePicture,
                        ),
                ),
            ],
          ),
          if (message != null) FormStatus(message),
          // Role and date only come from the server.
          if (createdAt != null) ...[
            CardBadge(profile.isAdmin ? 'Admin' : 'Student'),
            Text(
              'Member since ${formatDate(createdAt)}',
              style: const TextStyle(color: AppColors.ink, fontSize: 15),
            ),
          ],
        ],
      ),
    );
  }
}

class _NameForm extends StatefulWidget {
  const _NameForm(this.profile, {super.key});

  final Profile profile;

  @override
  State<_NameForm> createState() => _NameFormState();
}

class _NameFormState extends State<_NameForm> {
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _email = TextEditingController(text: widget.profile.email);
  bool _isBusy = false;
  FormMessage? _message;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2 || name.length > 100) {
      setState(
        () => _message = const FormMessage.error(
          'Full name must be between 2 and 100 characters.',
        ),
      );
      return;
    }
    final auth = context.read<AuthController>();
    setState(() {
      _isBusy = true;
      _message = null;
    });
    FormMessage result;
    try {
      auth.updateProfile(await auth.profiles.rename(name));
      result = const FormMessage('Profile updated successfully.');
    } on ApiException catch (error) {
      result = FormMessage.error(error.message);
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _message = result;
    });
  }

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        LabeledField(
          label: 'Full name',
          controller: _name,
          maxLength: 100,
          autofillHints: const [AutofillHints.name],
          onSubmitted: _isBusy ? () {} : _save,
        ),
        LabeledField(
          label: 'Email address',
          controller: _email,
          enabled: false,
        ),
        const SizedBox(height: 0),
        AppButton(
          _isBusy ? 'Saving...' : 'Save changes',
          onPressed: _isBusy ? null : _save,
        ),
        FormStatus(_message),
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            'Log out',
            kind: ButtonKind.outline,
            onPressed: context.read<AuthController>().logOut,
          ),
        ),
      ],
    ),
  );
}
