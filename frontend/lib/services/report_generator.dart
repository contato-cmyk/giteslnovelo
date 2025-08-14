import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class ReportGenerator {
  // Formatter for currency
  static final _currencyFormat = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  // Main method to generate and display the PDF
  static Future<void> generateInvestmentReport({
    // User inputs
    required String investmentProfile,
    required String state,
    required String distributor,
    required String tariffGroup,
    required double investmentSize,
    required double monthlyConsumptionKwh,
    required double averageTariff,
    required int connectionYear,
    required double systemCostPerKwp,
    required double annualDegradationRate,
    required double systemLossFactor,
    required double annualOMCostPerKwp,
    // Calculation results
    required double roi,
    required double paybackYears,
    // LLM suggestion
    required String llmSuggestion,
  }) async {
    final pdf = pw.Document();

    // Load logo from assets
    final logoImage = pw.MemoryImage(
      (await rootBundle.load('assets/images/logonovelo.png')).buffer.asUint8List(),
    );

    // Determine recommended business model
    final double estimatedKwpNeeded = monthlyConsumptionKwh / (4.5 * (1 - systemLossFactor) * 30); // Simplified generation estimate
    final double estimatedGeneration = estimatedKwpNeeded * 4.5 * 365;
    final String recommendedModel = (monthlyConsumptionKwh * 12) > (estimatedGeneration * 0.8)
        ? 'Autoconsumo Remoto'
        : 'Geração Compartilhada (via Consórcio ou Cooperativa)';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        header: (context) => _buildHeader(logoImage),
        footer: (context) => _buildFooter(),
        build: (context) => [
          pw.Header(text: 'Relatório de Análise de Investimento', level: 0),
          pw.Divider(thickness: 2),
          pw.SizedBox(height: 20),
          _buildSectionTitle('1. Dados do Projeto'),
          _buildDataTable({
            'Perfil de Investimento': investmentProfile,
            'Localização (UF)': state,
            'Distribuidora': distributor,
            'Grupo Tarifário': tariffGroup,
            'Ano de Conexão (Lei 14.300)': connectionYear.toString(),
            'Investimento Inicial': _currencyFormat.format(investmentSize),
            'Consumo Médio Mensal': '${monthlyConsumptionKwh.toStringAsFixed(0)} kWh',
          }),
          pw.SizedBox(height: 20),
          _buildSectionTitle('2. Parâmetros da Simulação'),
          _buildDataTable({
            'Custo do Sistema por kWp': _currencyFormat.format(systemCostPerKwp),
            'Taxa de Degradação Anual': '${(annualDegradationRate * 100).toStringAsFixed(2)}%',
            'Fator de Perdas do Sistema': '${(systemLossFactor * 100).toStringAsFixed(1)}%',
            'Custo Anual de O&M por kWp': _currencyFormat.format(annualOMCostPerKwp),
          }),
          pw.SizedBox(height: 20),
          _buildSectionTitle('3. Resultados da Análise Financeira'),
          _buildResultsTable(roi, paybackYears),
          pw.SizedBox(height: 20),
          _buildSectionTitle('4. Modelo de Negócio Recomendado'),
          pw.Paragraph(
            text: recommendedModel,
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.green800),
          ),
          pw.Paragraph(
            text: recommendedModel == 'Autoconsumo Remoto'
                ? 'O seu consumo mensal é compatível com a geração estimada da usina, tornando o Autoconsumo Remoto o modelo mais simples e direto para abater os custos de energia de suas propriedades.'
                : 'A geração estimada da usina é significativamente maior que seu consumo individual. Para viabilizar o projeto e maximizar o retorno, recomenda-se a união com outros consumidores através de um consórcio ou cooperativa.',
          ),
          pw.SizedBox(height: 20),
          _buildSectionTitle('5. Análise do Consultor de IA'),
          pw.Paragraph(text: llmSuggestion),
        ],
      ),
    );

    // Display the PDF
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  static pw.Widget _buildHeader(pw.MemoryImage logo) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Relatório Confidencial', style: const pw.TextStyle(color: PdfColors.grey)),
          pw.SizedBox(
            height: 50,
            child: pw.Image(logo),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text('ESL-Novelo - Soluções em Energia | www.eslnovelo.com', style: const pw.TextStyle(color: PdfColors.grey, fontStyle: pw.FontStyle.italic)),
        ],
      ),
    );
  }

  static pw.Widget _buildSectionTitle(String title) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey800)),
        pw.SizedBox(height: 8),
      ],
    );
  }

  static pw.Widget _buildDataTable(Map<String, String> data) {
    return pw.Table.fromTextArray(
      cellPadding: const pw.EdgeInsets.all(5),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey600),
      cellAlignment: pw.Alignment.centerLeft,
      data: data.entries.map((e) => [e.key, e.value]).toList(),
    );
  }

  static pw.Widget _buildResultsTable(double roi, double paybackYears) {
    return pw.Table.fromTextArray(
      cellPadding: const pw.EdgeInsets.all(10),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.green800),
      cellStyle: pw.TextStyle(fontSize: 12),
      cellAlignment: pw.Alignment.center,
      data: [
        ['ROI Anual Estimado', 'Tempo de Retorno (Payback)'],
        ['${NumberFormat.decimalPercentPattern(decimalDigits: 1).format(roi / 100)}', '${paybackYears.toStringAsFixed(1)} anos'],
      ],
    );
  }
}