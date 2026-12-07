import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sabt/ui/kit/kit.dart';

/// Официальный URL политики конфиденциальности Sabt (Guideline 5.1.1(i)).
const String sabtPrivacyPolicyUrl = 'https://business.sabt.tj/privacy-policy/';

/// Шторка с кратким описанием обработки данных и ссылкой на полную политику Sabt.
Future<void> showPrivacyPolicySheet(BuildContext context) {
  return showSabtSheet<void>(
    context,
    builder: (sheetCtx) => const _PrivacyPolicySheetBody(),
  );
}

class _PrivacyPolicySheetBody extends StatelessWidget {
  const _PrivacyPolicySheetBody();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SabtSheet(
      title: 'Политика конфиденциальности',
      footer: SabtButton(
        label: 'Понятно',
        expand: true,
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PolicyPoint(
            icon: AppIcons.profile,
            tone: SabtIconTone.violet,
            title: 'Какие данные используются',
            body: 'Имя, номер телефона и рабочие данные студии используются только для входа в кабинет и управления записями клиентов.',
          ),
          const SizedBox(height: 10),
          const _PolicyPoint(
            icon: AppIcons.securitySafe,
            tone: SabtIconTone.emerald,
            title: 'Без рекламы и трекинга',
            body: 'Sabt не отслеживает действия в других приложениях и не передаёт персональные данные рекламным сетям.',
          ),
          const SizedBox(height: 10),
          const _PolicyPoint(
            icon: AppIcons.devices,
            tone: SabtIconTone.indigo,
            title: 'Управление и удаление',
            body: 'Вы можете изменить профиль, завершить активные сессии или удалить аккаунт в любое время в разделе «Профиль».',
          ),
          const SizedBox(height: SabtSpace.l),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(SabtRadius.card),
              border: Border.all(color: c.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Полная версия документа',
                  style: SabtText.footnoteMedium.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sabtPrivacyPolicyUrl,
                  style: SabtText.bodyStrong.copyWith(color: c.primaryText),
                ),
                const SizedBox(height: 10),
                SabtButton(
                  label: 'Скопировать ссылку',
                  variant: SabtButtonVariant.tint,
                  size: SabtButtonSize.small,
                  icon: AppIcons.copy,
                  expand: true,
                  onPressed: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: sabtPrivacyPolicyUrl),
                    );
                    if (!context.mounted) return;
                    SabtToast.show(context, 'Ссылка скопирована');
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyPoint extends StatelessWidget {
  const _PolicyPoint({
    required this.icon,
    required this.tone,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final SabtIconTone tone;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(SabtRadius.card),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SabtIconBadge(icon: icon, tone: tone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: SabtText.calloutStrong.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: SabtText.footnote.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
