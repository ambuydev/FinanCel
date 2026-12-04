import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/ai_assistant/data/receipt_scanner_service.dart';
import 'package:financel/features/proyectos/domain/project.dart';

void main() {
  group('ReceiptScannerService Tests', () {
    test('parses Devoto receipt stripping ADENDA promotional section and dates', () {
      const rawText = 'Devoto\nDEVOTO HNOS S.A. RUT 210297450018\n30/11/2026\nTOTAL : \$ 2086.54\nTarjeta Credito/Debito \$ 2086.54\nPago total \$ 2086.54\nADENDA\nVT:21184\nBENEFICIOS POR PROMOCION\nHipermas Noviembre 2026\nDescuento: 32.00';
      final receipt = ReceiptScannerService.parseReceiptText(rawText);

      expect(receipt.merchantName, equals('Devoto'));
      expect(receipt.amountUyu, equals(2086.54));
    });

    test('parses Movie Portones POS ticket ignoring EMV AID chip code A0000000031010', () {
      const rawText = 'VENTA VISA\nMOVIE PORTONES\nPORTONES SHOPPING\nAut.: 461662\nNo Fact.: 3741000\nTOTAL:\t\$ 400.00\nVISA CREDITO\tA0000000031010\n*** COPIA CLIENTE ***';
      final receipt = ReceiptScannerService.parseReceiptText(rawText);

      expect(receipt.merchantName, equals('Movie Portones'));
      expect(receipt.amountUyu, equals(400.0));
    });

    test('parses KService receipt with Spanish formatted total A Pagar 2.646,57', () {
      const rawText = 'KService\nwww.kservice.uy\nSmartwatch Reloj Redmi 6 Lite\nTotal A Pagar: \$ 2.646,57';
      final receipt = ReceiptScannerService.parseReceiptText(rawText);

      expect(receipt.merchantName, equals('KService'));
      expect(receipt.amountUyu, equals(2646.57));
    });

    test('parses D house receipt with Spanish formatted total 3.869,00', () {
      const rawText = 'D house\nUruforus Discount House\nGILES Dark Brown 10.0\nTotal \$ 3.869,00';
      final receipt = ReceiptScannerService.parseReceiptText(rawText);

      expect(receipt.merchantName, equals('D house'));
      expect(receipt.amountUyu, equals(3869.00));
    });

    test('parses receipt with secondary USD currency', () {
      const rawText = 'BARRACA RAMOS\nTOTAL U\$S: 250,50';
      final receipt = ReceiptScannerService.parseReceiptText(rawText, primaryCurrency: 'UYU', secondaryCurrency: 'USD');

      expect(receipt.merchantName, equals('Barraca Ramos'));
      expect(receipt.amountUsd, equals(250.50));
      expect(receipt.amountUyu, equals(0.0));
    });

    test('matches project ID when receipt mentions project name', () {
      final now = DateTime.now();
      final projects = [
        Project(id: 'proj_obras', name: 'Invernadero A', createdAt: now, updatedAt: now),
      ];

      const rawText = 'COMPRA INSUMOS PARA INVERNADERO A\nTOTAL: 3400';
      final receipt = ReceiptScannerService.parseReceiptText(rawText, availableProjects: projects);

      expect(receipt.projectId, equals('proj_obras'));
      expect(receipt.category, equals('Proyecto'));
      expect(receipt.amountUyu, equals(3400.0));
    });
  });
}
