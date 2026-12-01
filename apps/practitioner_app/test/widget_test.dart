import 'package:flutter_test/flutter_test.dart';
import 'package:practitioner_app/main.dart';
import 'package:practitioner_app/services/portal_state.dart';

void main() {
  testWidgets('PractitionerApp renders login screen when signed out', (tester) async {
    final state = PortalState();
    await tester.pumpWidget(PractitionerApp(state: state));
    expect(find.text('Profilease Portal'), findsOneWidget);
    expect(find.text('Sign In to Portal'), findsOneWidget);
  });
}
