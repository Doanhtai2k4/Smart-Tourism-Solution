import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/features/chat/screen/widgets/chat_markdown.dart';

void main() {
  testWidgets('renders Markdown tables as formatted table widgets', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChatMarkdown(
              data: '| Ngày | Hoạt động |\n| --- | --- |\n| 1 | Tham quan |',
              onOpenLink: _ignoreLink,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Table), findsOneWidget);
    expect(find.text('Ngày'), findsOneWidget);
    expect(find.text('Tham quan'), findsOneWidget);
  });

  testWidgets('routes Markdown link taps to the link callback', (tester) async {
    String? openedUrl;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMarkdown(
            data: '[Mở bản đồ](https://maps.google.com)',
            onOpenLink: (url) => openedUrl = url,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(SelectableText));

    expect(openedUrl, 'https://maps.google.com');
  });

  testWidgets('does not request non-HTTPS Markdown images', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ChatMarkdown(
            data: '![Ảnh không an toàn](http://example.com/image.jpg)',
            onOpenLink: _ignoreLink,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('renders HTTPS Markdown images and opens them on tap', (
    tester,
  ) async {
    String? openedUrl;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMarkdown(
            data: '![Đà Lạt](https://images.example.com/dalat.jpg)',
            onOpenLink: (url) => openedUrl = url,
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
    await tester.tap(find.byType(Image));
    expect(openedUrl, 'https://images.example.com/dalat.jpg');
  });
}

void _ignoreLink(String url) {}
