import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yemen_real_estate_portal/features/admin/presentation/widgets/admin_paged_list.dart';
import 'package:yemen_real_estate_portal/l10n/app_localizations.dart';

void main() {
  Future<void> pumpList(WidgetTester tester, Widget list) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en', 'US'),
        home: Scaffold(body: SizedBox(height: 320, child: list)),
      ),
    );
    await tester.pump();
  }

  testWidgets('prefix mode reveals one page at a time', (tester) async {
    final items = List.generate(5, (index) => 'Row $index');
    await pumpList(
      tester,
      AdminPagedList<String>(
        items: items,
        pageSize: 2,
        itemBuilder: (_, item, __) => ListTile(title: Text(item)),
      ),
    );

    expect(find.text('Row 0'), findsOneWidget);
    expect(find.text('Row 2'), findsNothing);

    await tester.tap(find.byIcon(Icons.expand_more_rounded));
    await tester.pump();
    expect(find.text('Row 2'), findsOneWidget);
    expect(find.text('Row 4'), findsNothing);

    await tester.tap(find.byIcon(Icons.expand_more_rounded));
    await tester.pump();
    expect(find.text('Row 4'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more_rounded), findsNothing);
  });

  testWidgets('external paging renders only fetched rows', (tester) async {
    await pumpList(tester, const _ExternalPagedList());

    expect(find.text('Row 0'), findsOneWidget);
    expect(find.text('Row 2'), findsNothing);

    await tester.tap(find.byIcon(Icons.expand_more_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Row 2'), findsOneWidget);
    expect(find.text('Row 3'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more_rounded), findsNothing);
  });

  testWidgets('external paging disables the button while loading', (
    tester,
  ) async {
    await pumpList(
      tester,
      AdminPagedList<String>(
        items: const ['Row 0'],
        hasMore: true,
        isLoadingMore: true,
        onLoadMore: () async {},
        itemBuilder: (_, item, __) => ListTile(title: Text(item)),
      ),
    );

    final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}

class _ExternalPagedList extends StatefulWidget {
  const _ExternalPagedList();

  @override
  State<_ExternalPagedList> createState() => _ExternalPagedListState();
}

class _ExternalPagedListState extends State<_ExternalPagedList> {
  final _items = <String>['Row 0', 'Row 1'];

  Future<void> _loadMore() async {
    await Future<void>.delayed(Duration.zero);
    setState(() => _items.addAll(['Row 2', 'Row 3']));
  }

  @override
  Widget build(BuildContext context) => AdminPagedList<String>(
    items: _items,
    hasMore: _items.length < 4,
    onLoadMore: _loadMore,
    itemBuilder: (_, item, __) => ListTile(title: Text(item)),
  );
}
