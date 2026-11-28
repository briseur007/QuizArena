import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiz_arena/core/router/pending_invite.dart';
import 'package:quiz_arena/features/auth/presentation/widgets/auth_widgets.dart';

void main() {
  testWidgets('bandeau d’invitation : affiché tant qu’un lien attend, la croix l’annule', (tester) async {
    final invite = PendingInvite();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: InviteBanner(invite: invite)),
      ),
    );
    expect(find.textContaining('Invitation au cours'), findsNothing);

    invite.value = 'MOBL3A';
    await tester.pump();
    expect(find.textContaining('Invitation au cours MOBL3A'), findsOneWidget);

    await tester.tap(find.byTooltip('Ignorer l’invitation'));
    await tester.pump();
    expect(invite.value, isNull);
    expect(find.textContaining('Invitation au cours'), findsNothing);
  });
}
