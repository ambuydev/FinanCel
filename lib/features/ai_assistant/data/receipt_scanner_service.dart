import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../../core/constants/api_constants.dart';
import '../../proyectos/domain/project.dart';

class ParsedReceipt {
  final String merchantName;
  final double amountUyu;
  final double amountUsd;
  final String category;
  final DateTime? date;
  final String? projectId;
  final String? imagePath;
  final bool processedByAi;
  final String? aiErrorMessage;

  const ParsedReceipt({
    required this.merchantName,
    this.amountUyu = 0.0,
    this.amountUsd = 0.0,
    this.category = 'Sin categoría',
    this.date,
    this.projectId,
    this.imagePath,
    this.processedByAi = false,
    this.aiErrorMessage,
  });

  ParsedReceipt copyWith({
    String? merchantName,
    double? amountUyu,
    double? amountUsd,
    String? category,
    DateTime? date,
    String? projectId,
    String? imagePath,
    bool? processedByAi,
    String? aiErrorMessage,
  }) {
    return ParsedReceipt(
      merchantName: merchantName ?? this.merchantName,
      amountUyu: amountUyu ?? this.amountUyu,
      amountUsd: amountUsd ?? this.amountUsd,
      category: category ?? this.category,
      date: date ?? this.date,
      projectId: projectId ?? this.projectId,
      imagePath: imagePath ?? this.imagePath,
      processedByAi: processedByAi ?? this.processedByAi,
      aiErrorMessage: aiErrorMessage ?? this.aiErrorMessage,
    );
  }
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

  /// Performs Vision AI receipt analysis (Gemini 1.5 Flash or ML Kit OCR fallback)
  Future<ParsedReceipt> analyzeImageWithVisionAi(
    XFile imageFile, {
    List<Project> availableProjects = const [],
    String primaryCurrency = 'UYU',
    String? secondaryCurrency = 'USD',
  }) async {
    String? lastError;

    // 1. Attempt Gemini 1.5 Flash Vision HTTP API call with x-goog-api-key header
    if (ApiConstants.geminiApiKey.isNotEmpty) {
      try {
        final bytes = await imageFile.readAsBytes();
        final base64Image = base64Encode(bytes);

        final client = HttpClient();
        final request = await client.postUrl(
          Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent'),
        );

        request.headers.set('Content-Type', 'application/json');
        request.headers.set('x-goog-api-key', ApiConstants.geminiApiKey);

        final payload = {
          'contents': [
            {
              'parts': [
                {
                  'text': 'Actúa como un auditor contable profesional internacional. Analiza la imagen de este comprobante impreso (boleta, ticket, e-Factura o recibo).\n'
                      'Extrae los siguientes datos en formato JSON estricto:\n'
                      '1. "comercio": El nombre comercial o empresa emisora (Ej: "Movie Portones", "KService", "D house", "Devoto", "ANCAP"). Ignora marcas de tarjetas como VISA o MasterCard.\n'
                      '2. "monto": El Monto TOTAL NETO efectivamente cobrado/pagado al final por el cliente. Ignora subtotales, desgloses de IVA/VAT, cupones de la sección ADENDA, precios unitarios y códigos de barras.\n'
                      '3. "moneda": "UYU" si el precio es en pesos (\$), o "USD" si es en dólares (U\$S).\n\n'
                      'Devuelve únicamente el objeto JSON sin texto adicional:\n'
                      '{"comercio": "String", "monto": 0.00, "moneda": "UYU"}'
                },
                {
                  'inlineData': {
                    'mimeType': 'image/jpeg',
                    'data': base64Image,
                  }
                }
              ]
            }
          ]
        };

        request.add(utf8.encode(jsonEncode(payload)));
        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        debugPrint('Gemini Vision HTTP Response (${response.statusCode}): $responseBody');

        if (response.statusCode == 200 && responseBody.contains('{')) {
          final jsonMap = jsonDecode(responseBody) as Map<String, dynamic>;
          final candidates = jsonMap['candidates'] as List?;
          if (candidates != null && candidates.isNotEmpty) {
            final content = candidates.first['content'] as Map?;
            final parts = content?['parts'] as List?;
            if (parts != null && parts.isNotEmpty) {
              final text = parts.first['text'] as String? ?? '';
              final jsonStart = text.indexOf('{');
              final jsonEnd = text.lastIndexOf('}') + 1;

              if (jsonStart >= 0 && jsonEnd > jsonStart) {
                final cleanJson = text.substring(jsonStart, jsonEnd).replaceAll('\n', '').replaceAll('\r', '');
                final matchComercio = RegExp(r'"comercio"\s*:\s*"([^"]+)"').firstMatch(cleanJson);
                final matchMonto = RegExp(r'"monto"\s*:\s*([\d.]+)').firstMatch(cleanJson);
                final matchMoneda = RegExp(r'"moneda"\s*:\s*"([^"]+)"').firstMatch(cleanJson);

                if (matchComercio != null && matchMonto != null) {
                  final merchant = matchComercio.group(1)!;
                  final amount = double.tryParse(matchMonto.group(1)!) ?? 0.0;
                  final currency = matchMoneda?.group(1) ?? 'UYU';

                  String? matchedProjectId;
                  for (final p in availableProjects) {
                    if (merchant.toLowerCase().contains(p.name.toLowerCase()) ||
                        (p.clientName.isNotEmpty && merchant.toLowerCase().contains(p.clientName.toLowerCase()))) {
                      matchedProjectId = p.id;
                      break;
                    }
                  }

                  return ParsedReceipt(
                    merchantName: merchant,
                    amountUyu: currency == 'UYU' ? amount : 0.0,
                    amountUsd: currency == 'USD' ? amount : 0.0,
                    category: matchedProjectId != null ? 'Proyecto' : 'Comprobantes',
                    date: DateTime.now(),
                    projectId: matchedProjectId,
                    imagePath: imageFile.path,
                    processedByAi: true,
                  );
                }
              }
            }
          }
        } else {
          lastError = 'HTTP ${response.statusCode}: $responseBody';
        }
      } catch (e) {
        lastError = e.toString();
        debugPrint('Gemini Vision AI Error: $e');
      }
    }

    // 2. ML Kit OCR Spatial Bottom-Up Parsing with ADENDA Cutoff Fallback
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
        ).copyWith(processedByAi: false, aiErrorMessage: lastError);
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
      ).copyWith(processedByAi: false, aiErrorMessage: lastError);
    } catch (e) {
      debugPrint('Error analyzing image with ML Kit Vision: $e');
      return parseReceiptText(
        imageFile.name,
        imagePath: imageFile.path,
        availableProjects: availableProjects,
        primaryCurrency: primaryCurrency,
        secondaryCurrency: secondaryCurrency,
      ).copyWith(processedByAi: false, aiErrorMessage: lastError ?? e.toString());
    }
  }

  /// Parses receipt details from OCR paper text using bottom-up semantic rules and ADENDA cutoff
  static ParsedReceipt parseReceiptText(
    String rawText, {
    String? imagePath,
    List<Project> availableProjects = const [],
    String primaryCurrency = 'UYU',
    String? secondaryCurrency = 'USD',
  }) {
    var clean = rawText.trim();

    // ADENDA Cutoff Rule: Remove everything below "ADENDA" or "BENEFICIOS POR PROMOCION"
    final adendaIndex = clean.toUpperCase().indexOf('ADENDA');
    if (adendaIndex > 0) {
      clean = clean.substring(0, adendaIndex).trim();
    }
    final promoIndex = clean.toUpperCase().indexOf('BENEFICIOS POR PROMOCION');
    if (promoIndex > 0) {
      clean = clean.substring(0, promoIndex).trim();
    }

    final lower = clean.toLowerCase();
    final lines = clean.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

    // 1. Detect Merchant Name from paper header or known patterns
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
          !lineLower.contains('venta visa') &&
          !lineLower.contains('visa credito') &&
          !lineLower.contains('mastercard') &&
          !lineLower.contains('uisa credito') &&
          !lineLower.contains('copia cliente') &&
          line.length > 2) {
        merchant = line;
        break;
      }
    }

    if (lower.contains('movie portones') || lower.contains('portones shopping') || lower.contains('movie')) {
      merchant = 'Movie Portones';
    } else if (lower.contains('d house') || lower.contains('dhouse') || lower.contains('discount house') || lower.contains('uruforus')) {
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

    // Scan lines
    for (final line in lines) {
      final lineLower = line.toLowerCase();

      // Ignore noise lines like CAE codes, EMV chip AID codes (A000...), RUT, dates, IVA or Subtotals
      if (lineLower.contains('cae') ||
          lineLower.contains('vencimiento') ||
          lineLower.contains('rut:') ||
          lineLower.contains('subtotal') ||
          lineLower.contains('iva tasa') ||
          lineLower.contains('a000') || // EMV Chip AID
          lineLower.contains('aut.:') ||
          lineLower.contains('no fact.:') ||
          lineLower.contains('lote:') ||
          lineLower.contains('term.:') ||
          lineLower.contains('copia cliente')) {
        continue;
      }

      // Check if line contains Total keywords
      if (lineLower.contains('total a pagar') ||
          lineLower.contains('total:') ||
          lineLower.contains('total ') ||
          lineLower.contains(r'total$') ||
          lineLower.contains('pago total') ||
          lineLower.contains('consumo final') ||
          lineLower.contains('total neto')) {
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

    // Fallback: Find first valid price in text that isn't a chip or ticket code
    if (netAmountFound == 0.0) {
      for (final line in lines) {
        final lineLower = line.toLowerCase();
        if (lineLower.contains('cae') ||
            lineLower.contains('rut:') ||
            lineLower.contains('a000') ||
            lineLower.contains('aut.:') ||
            lineLower.contains('no fact.:')) continue;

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

  /// Parses Spanish-formatted numbers (e.g. "2.646,57" -> 2646.57 or "3.869,00" -> 3869.00 or "2086.54" -> 2086.54)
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
