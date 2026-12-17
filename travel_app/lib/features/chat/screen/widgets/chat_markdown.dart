import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:google_fonts/google_fonts.dart';

class ChatMarkdown extends StatelessWidget {
  final String data;
  final ValueChanged<String> onOpenLink;

  const ChatMarkdown({super.key, required this.data, required this.onOpenLink});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = GoogleFonts.beVietnamPro(
      color: const Color(0xFF252A31),
      fontSize: 14,
      height: 1.5,
    );

    return MarkdownBody(
      data: data,
      selectable: true,
      softLineBreak: true,
      styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
        p: body,
        pPadding: const EdgeInsets.only(bottom: 2),
        h1: GoogleFonts.beVietnamPro(
          color: const Color(0xFF172B4D),
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        h2: GoogleFonts.beVietnamPro(
          color: const Color(0xFF172B4D),
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        h3: GoogleFonts.beVietnamPro(
          color: const Color(0xFF172B4D),
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        h1Padding: const EdgeInsets.only(top: 6, bottom: 4),
        h2Padding: const EdgeInsets.only(top: 6, bottom: 4),
        h3Padding: const EdgeInsets.only(top: 4, bottom: 2),
        a: GoogleFonts.beVietnamPro(
          color: theme.colorScheme.primary,
          decoration: TextDecoration.underline,
          fontWeight: FontWeight.w600,
        ),
        strong: GoogleFonts.beVietnamPro(
          color: const Color(0xFF172B4D),
          fontWeight: FontWeight.w700,
        ),
        blockSpacing: 10,
        listIndent: 20,
        tableHead: GoogleFonts.beVietnamPro(
          color: const Color(0xFF172B4D),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        tableBody: GoogleFonts.beVietnamPro(
          color: const Color(0xFF252A31),
          fontSize: 12,
          height: 1.4,
        ),
        tableColumnWidth: const IntrinsicColumnWidth(),
        tableBorder: TableBorder.all(
          color: const Color(0xFFDCE3EB),
          width: 0.7,
        ),
        tableCellsPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
        tableCellsDecoration: const BoxDecoration(color: Colors.white),
        tableHeadCellsDecoration: const BoxDecoration(color: Color(0xFFEAF2FF)),
        tableScrollbarThumbVisibility: false,
        blockquotePadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        blockquoteDecoration: const BoxDecoration(
          color: Color(0xFFEEF4FB),
          border: Border(left: BorderSide(color: Color(0xFF4387D8), width: 3)),
        ),
        code: GoogleFonts.robotoMono(
          color: const Color(0xFF344054),
          fontSize: 12,
          backgroundColor: const Color(0xFFE9EDF2),
        ),
      ),
      onTapLink: (label, href, title) {
        if (href != null) onOpenLink(href);
      },
      imageBuilder: (uri, title, alt) => _buildImage(context, uri, alt),
    );
  }

  Widget _buildImage(BuildContext context, Uri uri, String? alt) {
    final width = (MediaQuery.sizeOf(context).width - 112)
        .clamp(160.0, 320.0)
        .toDouble();
    if (uri.scheme != 'https' || uri.host.isEmpty) {
      return _imagePlaceholder(width, alt);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: GestureDetector(
        onTap: () => onOpenLink(uri.toString()),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            uri.toString(),
            width: width,
            height: 180,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return SizedBox(
                width: width,
                height: 180,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return _imagePlaceholder(width, alt);
            },
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder(double width, String? alt) {
    return Container(
      width: width,
      height: 110,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EEF4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.image_not_supported_outlined, color: Colors.grey),
          if (alt != null && alt.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                alt,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 11,
                  color: Colors.grey,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
