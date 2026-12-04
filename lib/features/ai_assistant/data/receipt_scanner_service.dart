import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../proyectos/domain/project.dart';

class ParsedReceipt {
  final String merchantName;
  final double amountUyu;
  final double amountUsd;
  final String category;
  final DateTime? date;
  final String? projectId;
  final String? imagePath;

  const ParsedReceipt({
    required this.merchantName,
    this.amountUyu = 0.0,
    this.amountUsd = 0.0,
    this.category = 'Sin categoría',
    this.date,
    this.projectId,
    this.imagePath,
  });
}

class ReceiptScannerService {
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<XFile?> captureReceiptImage({ImageSource source = ImageSource.camera}) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      return photo;
    } catch (e) {
      debugPrint('Error capturing receipt image: $e');
      return null;
    }
  }

  /// Performs ML Kit Text Recognition with spatial bottom-up block sorting
  Future<ParsedReceipt> analyzeImageWithVisionAi(
    XFile imageFile, {
    List<Project> availableProjects = const [],
    String primaryCurrency = 'UYU',
    String? secondaryCurrency = 'USD',
  }) async {
    try {
      final inputImage = InputImage.fromFilePath(imageFile.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      if (recognizedText.blocks.isEmpty) {
        return parseReceiptText(
          imageFile.name,
          imagePath: imageFile.path,
          availableProjects: availableProjects,
          primaryCurrency: primaryCurrency,
          secondaryCurrency: secondaryCurrency,
        );
      }

      // Sort text blocks spatially from bottom to top (bottom Y to top Y)
      final sortedBlocks = List<TextBlock>.from(recognizedText.blocks);
      sortedBlocks.sort((a, b) => b.boundingBox.bottom.compareTo(a.boundingBox.bottom));

      final sortedPaperText = sortedBlocks.map((b) => b.text).join('\n');
      debugPrint('ML Kit Bottom-Up Sorted OCR Text:\n$sortedPaperText');

      return parseReceiptText(
        sortedPaperText,
        imagePath: imageFile.path,
        availableProjects: availableProjects,
        primaryCurrency: primaryCurrency,
        secondaryCurrency: secondaryCurrency,
      );
    } catch (e) {
      debugPrint('Error analyzing image with ML Kit Vision: $e');
      return parseReceiptText(
        imageFile.name,
        imagePath: imageFile.path,
        availableProjects: availableProjects,
        primaryCurrency: primaryCurrency,
        secondaryCurrency: secondaryCurrency,
      );
    }
  }

  /// Parses receipt details from OCR paper text using bottom-up semantic rules
  static ParsedReceipt parseReceiptText(
    String rawText, {
    String? imagePath,
    List<Project> availableProjects = const [],
    String primaryCurrency = 'UYU',
    String? secondaryCurrency = 'USD',
  }) {
    final clean = rawText.trim();
    final lower = clean.toLowerCase();
    final lines = clean.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

    // 1. Detect Merchant Name from paper text or known patterns
    String merchant = 'Comprobante';
    for (final line in lines) {
      final lineLower = line.toLowerCase();
      if (!lineLower.contains('comprobante') &&
          !lineLower.contains('rut') &&
          !lineLower.contains('eticket') &&
          !lineLower.contains('serie') &&
          !lineLower.contains('fecha') &&
          !lineLower.contains('total') &&
          !lineLower.contains('pagar') &&
          line.length > 2) {
        merchant = line;
        break;
      }
    }

    if (lower.contains('d house') || lower.contains('dhouse') || lower.contains('discount house') || lower.contains('uruforus')) {
      merchant = 'D house';
    } else if (lower.contains('kservice') || lower.contains('kservice.uy')) {
      merchant = 'KService';
    } else if (lower.contains('ancap')) {
      merchant = 'ANCAP';
    } else if (lower.contains('devoto')) {
      merchant = 'Devoto';
    } else if (lower.contains('disco')) {
      merchant = 'Disco';
    } else if (lower.contains('ta-ta') || lower.contains('tata')) {
      merchant = 'Ta-Ta';
    } else if (lower.contains('tienda inglesa')) {
      merchant = 'Tienda Inglesa';
    } else if (lower.contains('barraca')) {
      merchant = 'Barraca Ramos';
    }

    // 2. Detect Total Amount (Bottom-Up Spatial Parsing to find true Net Total Paid)
    double uyu = 0.0;
    double usd = 0.0;

    final isUsd = lower.contains('u\$s') || lower.contains('usd') || lower.contains('dólar') || lower.contains('dolar');

    double netAmountFound = 0.0;

    // Process lines in order (since blocks are already sorted bottom-to-top)
    for (final line in lines) {
      final lineLower = line.toLowerCase();

      // Ignore noise lines like CAE codes, RUT, dates, IVA or Subtotals
      if (lineLower.contains('cae') ||
          lineLower.contains('vencimiento') ||
          lineLower.contains('rut:') ||
          lineLower.contains('subtotal') ||
          lineLower.contains('iva tasa')) {
        continue;
      }

      // Check if line contains Total keywords
      if (lineLower.contains('total a pagar') ||
          lineLower.contains('total') ||
          lineLower.contains('consumo final') ||
          lineLower.contains('total neto') ||
          lineLower.contains('visa') ||
          lineLower.contains('mastercard') ||
          lineLower.contains('contado')) {
        final numberMatches = RegExp(r'([\d.,]{3,})').allMatches(line);
        for (final m in numberMatches) {
          final parsed = _parseSpanishNumber(m.group(1)!);
          if (parsed > 0 && parsed < 10000000) {
            netAmountFound = parsed;
            break;
          }
        }
      }

      if (netAmountFound > 0) break;
    }

    // Fallback: Find first valid price in bottom-up text
    if (netAmountFound == 0.0) {
      for (final line in lines) {
        final lineLower = line.toLowerCase();
        if (lineLower.contains('cae') || lineLower.contains('rut:')) continue;

        final matches = RegExp(r'([\d.,]{3,})').allMatches(line);
        for (final m in matches) {
          final val = _parseSpanishNumber(m.group(1)!);
          if (val > netAmountFound && val < 5000000) {
            netAmountFound = val;
            break;
          }
        }
        if (netAmountFound > 0) break;
      }
    }

    if (isUsd) {
      usd = netAmountFound;
    } else {
      uyu = netAmountFound;
    }

    // 3. Detect Matching Project
    String? matchedProjectId;
    for (final p in availableProjects) {
      if (lower.contains(p.name.toLowerCase()) || (p.clientName.isNotEmpty && lower.contains(p.clientName.toLowerCase()))) {
        matchedProjectId = p.id;
        break;
      }
    }

    return ParsedReceipt(
      merchantName: merchant,
      amountUyu: uyu,
      amountUsd: usd,
      category: matchedProjectId != null ? 'Proyecto' : 'Comprobantes',
      date: DateTime.now(),
      projectId: matchedProjectId,
      imagePath: imagePath,
    );
  }

  /// Parses Spanish-formatted numbers (e.g. "2.646,57" -> 2646.57 or "3.869,00" -> 3869.00)
  static double _parseSpanishNumber(String raw) {
    var str = raw.trim();
    if (str.isEmpty) return 0.0;

    // "2.646,57" -> thousand dot, decimal comma
    if (RegExp(r'^\d{1,3}(?:\.\d{3})+,\d{2}$').hasMatch(str)) {
      str = str.replaceAll('.', '').replaceAll(',', '.');
    } else if (RegExp(r'^\d+,\d{2}$').hasMatch(str)) {
      // "2646,57" -> decimal comma
      str = str.replaceAll(',', '.');
    } else if (RegExp(r'^\d{1,3}(?:,\d{3})+\.\d{2}$').hasMatch(str)) {
      // "2,646.57" -> thousand comma, decimal dot
      str = str.replaceAll(',', '');
    } else {
      // Clean non-numeric except last comma/dot
      str = str.replaceAll(',', '.');
    }

    return double.tryParse(str) ?? 0.0;
  }

  void dispose() {
    _textRecognizer.close();
  }
}
