import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:niko_desktop/l10n/strings.dart';
import 'package:niko_desktop/screens/share_dialog.dart';
import 'package:niko_desktop/theme/niko_theme.dart';
import 'package:niko_desktop/ui/qr_code.dart';

import 'fonts.dart';

/// The QR code of a profile's link (NikoQrCode) and the dialog that shows it (ShareDialog) with no daemon behind it;
/// the row's button and the daemon's refusals are main_screen_test's.
void main() {
  setUpAll(loadFonts);

  const link = 'vless://00000000-0000-0000-0000-000000000001@example.com:443#test';

  Widget frame(Widget child) => MediaQuery(
    data: const MediaQueryData(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: NikoTheme(colors: NikoColors.light, child: child),
    ),
  );

  testWidgets('a link is a matrix, drawn as dark modules on a light card', (tester) async {
    final image = encodeQr(link)!;
    // a version is 4 modules a step from 21; this link fits a small one
    expect((image.moduleCount - 17) % 4, 0);
    expect(image.moduleCount, lessThan(61));
    await tester.pumpWidget(frame(Center(child: NikoQrCode(image: image, size: 200))));
    final paint = tester.renderObject(
      find.descendant(of: find.byType(NikoQrCode), matching: find.byType(CustomPaint)).first,
    );
    expect(
      paint,
      paints
        ..rect(color: NikoColors.light.surface0)
        ..rect(color: NikoColors.light.ink),
    );
  });

  test('nothing to encode, and a link too long for the largest code, give no matrix', () {
    expect(encodeQr(''), isNull);
    expect(encodeQr('x' * 3000), isNull);
  });

  Future<void> open(WidgetTester tester, String text, {Future<void> Function(String)? copy}) async {
    tester.view.physicalSize = const Size(960, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      frame(
        ShareDialog(
          name: 'Тест',
          strings: NikoStrings.of(const Locale('ru')),
          load: () async => text,
          copy: copy ?? (_) async {},
          onClose: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a link too long for a code says so, and still copies', (tester) async {
    final long = 'https://example.com/${'x' * 3000}';
    String? copied;
    await open(tester, long, copy: (text) async => copied = text);
    await tester.tap(find.text('Показать'));
    await tester.pump();
    expect(find.byType(NikoQrCode), findsNothing);
    expect(find.text('Ссылка слишком длинная для QR-кода: скопируйте её'), findsOneWidget);
    await tester.tap(find.text('Копировать'));
    await tester.pump();
    expect(copied, long);
  });

  testWidgets('a link that cannot be copied is said, without the link', (tester) async {
    await open(tester, link, copy: (_) async => throw StateError('no clipboard'));
    await tester.tap(find.text('Копировать'));
    await tester.pump();
    expect(find.text('Не скопировано'), findsOneWidget);
    expect(find.text('Bad state: no clipboard'), findsOneWidget);
    expect(find.textContaining('vless://'), findsNothing);
  });
}
