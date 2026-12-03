import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/stats.dart';

class PdfService {
  /// Generates the salon report and opens the share sheet.
  static Future<void> exportRapport(Stats stats, String salonName) async {
    final doc = pw.Document();

    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // ---------- HEADER ----------
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(salonName,
                    style: pw.TextStyle(
                        fontSize: 20, fontWeight: pw.FontWeight.bold)),
                pw.Text('Rapport du $dateStr',
                    style: const pw.TextStyle(fontSize: 10)),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // ---------- KPI BLOCK ----------
          pw.Text('Indicateurs',
              style: pw.TextStyle(
                  fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _kpi('Services', '${stats.totalServices}'),
              _kpi('Coiffeurs', '${stats.totalCoiffeurs}'),
              _kpi('Clients', '${stats.totalClients}'),
              _kpi('RDV aujourd\'hui', '${stats.todayRdv}'),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.deepPurple50,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Chiffre d\'affaires (mois)',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text('${stats.revenueMonth.toStringAsFixed(0)} FRANCS',
                    style: pw.TextStyle(
                        fontSize: 14, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),

          pw.SizedBox(height: 20),

          // ---------- TOP SERVICES ----------
          if (stats.topServices.isNotEmpty) ...[
            pw.Text('Services les plus demandés',
                style: pw.TextStyle(
                    fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: ['Service', 'Nombre de RDV'],
              data: stats.topServices
                  .map((s) => [s.nom, s.count.toString()])
                  .toList(),
              headerStyle:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
            ),
            pw.SizedBox(height: 20),
          ],

          // ---------- TODAY'S APPOINTMENTS ----------
          pw.Text('Rendez-vous du jour',
              style: pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          if (stats.todayList.isEmpty)
            pw.Text('Aucun rendez-vous aujourd\'hui.',
                style: const pw.TextStyle(fontSize: 10))
          else
            pw.TableHelper.fromTextArray(
              headers: ['Heure', 'Client', 'Coiffeur', 'Service', 'Statut'],
              data: stats.todayList.map((r) {
                final hh = r.dateHeure.hour.toString().padLeft(2, '0');
                final mm = r.dateHeure.minute.toString().padLeft(2, '0');
                return [
                  '$hh:$mm',
                  r.clientName ?? '-',
                  r.coiffeurName ?? '-',
                  r.serviceName ?? '-',
                  r.statutLabel,
                ];
              }).toList(),
              headerStyle:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
            ),

          pw.SizedBox(height: 24),
          pw.Divider(),
          pw.Text('Généré automatiquement par l\'application Salon',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey)),
        ],
      ),
    );

    // Hand off to the system share sheet (save / print / email)
    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'rapport_salon_${now.year}${now.month}${now.day}.pdf',
    );
  }

  static pw.Widget _kpi(String label, String value) {
    return pw.Container(
      width: 105,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        children: [
          pw.Text(value,
              style: pw.TextStyle(
                  fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 2),
          pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
    );
  }
}