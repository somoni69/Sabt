import 'package:material_ui/material_ui.dart';
import 'package:sabt_lite/core/network/api_error.dart';
import 'package:sabt_lite/core/utils/tj_phone.dart';
import 'package:sabt_lite/domain/models/user_profile.dart';
import 'package:sabt_lite/ui/features/auth/auth_controller.dart';
import 'package:sabt_lite/ui/features/auth/ui/widgets/sabt_phone_field.dart';
import 'package:sabt_lite/ui/kit/kit.dart';

Future<void> showEditProfileSheet(
  BuildContext context, {
  required AuthController authController,
  required UserProfile profile,
}) {
  return showSabtSheet<void>(
    context,
    builder: (_) => _EditProfileSheetBody(
      parentContext: context,
      authController: authController,
      profile: profile,
    ),
  );
}

class _EditProfileSheetBody extends StatefulWidget {
  const _EditProfileSheetBody({
    required this.parentContext,
    required this.authController,
    required this.profile,
  });

  final BuildContext parentContext;
  final AuthController authController;
  final UserProfile profile;

  @override
  State<_EditProfileSheetBody> createState() => _EditProfileSheetBodyState();
}

class _EditProfileSheetBodyState extends State<_EditProfileSheetBody> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _specialtyController;
  late final TextEditingController _descriptionController;

  bool _saving = false;
  String? _nameError;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.name);
    _phoneController = TextEditingController(
      text: TjPhone.formatLocal(widget.profile.phone),
    );
    _specialtyController = TextEditingController(
      text: widget.profile.specialty,
    );
    _descriptionController = TextEditingController(
      text: widget.profile.description,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _specialtyController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Введите имя');
      return;
    }

    setState(() {
      _saving = true;
      _nameError = null;
      _error = null;
    });

    try {
      await widget.authController.updateProfile(
        name: name,
        specialty: _specialtyController.text,
        description: _descriptionController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      if (widget.parentContext.mounted) {
        SabtToast.show(widget.parentContext, 'Профиль обновлён');
      }
    } on ApiError catch (err) {
      if (!mounted) return;
      setState(() {
        _nameError = err.fieldError('name');
        _error = _nameError == null ? err.message : null;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SabtSheet(
      title: 'Изменить профиль',
      footer: SabtButton(
        label: 'Сохранить изменения',
        expand: true,
        loading: _saving,
        onPressed: _submit,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Имя',
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              hintText: 'Введите имя',
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: SabtSpace.m),
          SabtPhoneField(controller: _phoneController, readOnly: true),
          const SizedBox(height: SabtSpace.m),
          Text(
            'Специализация (необязательно)',
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _specialtyController,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Например: Барбер, мастер-универсал',
            ),
          ),
          const SizedBox(height: SabtSpace.m),
          Text(
            'О себе (необязательно)',
            style: SabtText.footnoteMedium.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            style: SabtText.input.copyWith(color: c.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Короткое описание для клиентов',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: SabtSpace.m),
            Text(
              _error!,
              style: SabtText.footnoteMedium.copyWith(color: c.danger),
            ),
          ],
        ],
      ),
    );
  }
}
