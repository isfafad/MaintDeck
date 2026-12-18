import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:maint_deck/data/repositories/logbook_repository.dart';
import 'package:maint_deck/data/services/github_api_service.dart';
import 'package:maint_deck/data/services/local_storage_service.dart';
import 'package:maint_deck/data/services/secure_storage_service.dart';
import 'package:maint_deck/main.dart';
import 'package:maint_deck/ui/features/logbook/view_models/logbook_view_model.dart';

void main() {
  testWidgets('MaintDeck loads sample data and navigates across all 4 tabs', (
    WidgetTester tester,
  ) async {
    final repository = LogbookRepository(
      localStore: InMemoryLogbookLocalStore(),
      secretStore: InMemorySecretStore(),
      githubApiService: GithubApiService(
        client: MockClient((_) async => http.Response('{}', 200)),
      ),
    );
    final viewModel = LogbookViewModel(repository: repository);
    await viewModel.initialize();

    await tester.pumpWidget(MaintDeckApp(viewModel: viewModel));
    await tester.pumpAndSettle();

    expect(find.text('MaintDeck'), findsOneWidget);
    final sampleBtn = find.text('Muat Data Contoh');
    await tester.scrollUntilVisible(
      sampleBtn,
      200.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(sampleBtn, findsOneWidget);

    await tester.tap(sampleBtn);
    await tester.pumpAndSettle();

    // Verify sample counts appear on Dashboard (3 Wi-Fi APs, 2/9 active distribution categories).
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2/9'), findsOneWidget);

    Finder navTab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

    // Navigate to Logbook tab (Harian & Perawatan).
    await tester.tap(navTab('Logbook'));
    await tester.pumpAndSettle();
    expect(find.text('Uraian Aktivitas'), findsOneWidget);
    expect(find.text('Pembelajaran yang Diperoleh'), findsOneWidget);
    expect(find.text('Kendala yang Dialami'), findsOneWidget);

    // Switch segment to Riwayat Perawatan.
    await tester.tap(find.text('Riwayat Perawatan'));
    await tester.pumpAndSettle();
    expect(find.text('Pengecekan Rutin AP Ruang Kerja Utama'), findsOneWidget);

    // Navigate to Wi-Fi / AP tab and reveal SSID password.
    await tester.tap(navTab('Wi-Fi / AP'));
    await tester.pumpAndSettle();
    expect(find.text('KANTOR-AP-01'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pump();
    expect(find.text('WifiKerja#2026'), findsOneWidget);

    // Navigate to Project (Distribusi) tab and verify categories appear while legacy projects stay hidden.
    await tester.tap(navTab('Project'));
    await tester.pumpAndSettle();
    expect(find.text('Distribusi Kegiatan Logbook'), findsOneWidget);
    expect(find.text('Project Web/Aplikasi'), findsOneWidget);
    expect(
      find.text('Penataan Ulang 4 Wi-Fi Access Point Kantor'),
      findsNothing,
    );
  });
}
