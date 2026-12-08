import 'package:material_ui/material_ui.dart';
import 'package:sabt/app/theme/app_icons.dart';
import 'package:sabt/app/theme/sabt_dimens.dart';
import 'package:sabt/app/theme/sabt_typography.dart';
import 'package:sabt/app/theme/theme_context.dart';
import 'package:sabt/core/l10n/locale_controller.dart';
import 'package:sabt/ui/kit/sabt_button.dart';

/// Открывает фирменную шторку Sabt (радиус 24, ручка 36×5, затемнение `scrim`).
Future<T?> showSabtSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final c = context.colors;
  return showModalBottomSheet<T>(
    context: context,
    builder: builder,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.bg,
    barrierColor: c.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(SabtRadius.sheet),
      ),
    ),
  );
}

/// Каркас шторки: ручка, шапка с заголовком и кнопкой «×», прокручиваемый контент.
class SabtSheet extends StatelessWidget {
  const SabtSheet({
    super.key,
    required this.title,
    required this.child,
    this.footer,
    this.showDividers = true,
    this.circularCloseButton = false,
  });

  final String title;
  final Widget child;
  final Widget? footer;
  final bool showDividers;
  final bool circularCloseButton;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    final closeButton = circularCloseButton
        ? Semantics(
            button: true,
            label: l10n.close,
            onTap: () => Navigator.of(context).maybePop(),
            excludeSemantics: true,
            child: SizedBox.square(
              dimension: SabtSize.minTouch,
              child: Center(
                child: Material(
                  color: c.surfaceAlt,
                  shape: CircleBorder(side: BorderSide(color: c.border)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).maybePop(),
                    customBorder: const CircleBorder(),
                    child: SizedBox.square(
                      dimension: 36,
                      child: Center(
                        child: CloseGlyph(size: 16, color: c.textPrimary),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          )
        : SabtIconButton(
            tooltip: l10n.close,
            onPressed: () => Navigator.of(context).maybePop(),
            child: const CloseGlyph(size: 18),
          );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.only(bottom: viewInsetsBottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 6),
                child: Center(
                  child: Container(
                    width: SabtSize.sheetHandleWidth,
                    height: SabtSize.sheetHandleHeight,
                    decoration: BoxDecoration(
                      color: c.controlTrack,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  SabtSpace.sheetHorizontal,
                  4,
                  SabtSpace.l,
                  showDividers ? 14 : 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: SabtText.sheetTitle.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    closeButton,
                  ],
                ),
              ),
              if (showDividers)
                Divider(height: 1, thickness: 1, color: c.divider),
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    SabtSpace.sheetHorizontal,
                    showDividers ? SabtSpace.l : SabtSpace.s,
                    SabtSpace.sheetHorizontal,
                    footer == null ? safeBottom + 24 : SabtSpace.m,
                  ),
                  child: child,
                ),
              ),
              if (footer != null)
                Container(
                  decoration: BoxDecoration(
                    color: c.bg,
                    border: showDividers
                        ? Border(top: BorderSide(color: c.divider))
                        : null,
                  ),
                  padding: EdgeInsets.fromLTRB(
                    SabtSpace.sheetHorizontal,
                    SabtSpace.m,
                    SabtSpace.sheetHorizontal,
                    safeBottom + SabtSpace.l,
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
