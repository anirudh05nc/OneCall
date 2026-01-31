import 'package:callone/data/models/appointment.dart';
import 'package:callone/data/models/doctor.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';



class PdfService {
  Future<void> generatePrescriptionPdf({
    required Doctor doctor,
    required AppointmentModel appointment,
    required String patientName,
    required String patientEmail,
  }) async {
    final pdf = pw.Document();

    final font = await PdfGoogleFonts.openSansRegular();
    final fontBold = await PdfGoogleFonts.openSansBold();
    
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Center(
                child: pw.Text(
                  'ONECALL',
                  style: pw.TextStyle(
                    font: fontBold,
                    fontSize: 40,
                    color: PdfColors.blue900,
                  ),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Divider(thickness: 2, color: PdfColors.blue900),
              pw.SizedBox(height: 20),

              // Doctor & Clinic Info
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                   pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Dr. ${doctor.name}',
                        style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 18,
                          color: PdfColors.black,
                        ),
                      ),
                      pw.Text(
                        doctor.specialization,
                        style: pw.TextStyle(
                          font: font,
                          fontSize: 14,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      // Hospital name removed as it's not in the model
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Date: ${DateFormat('dd MMM yyyy').format(appointment.date)}',
                         style: pw.TextStyle(
                          font: font,
                          fontSize: 12,
                        ),
                      ),
                       pw.Text(
                        'Time: ${appointment.time}',
                         style: pw.TextStyle(
                          font: font,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 30),

              // Patient Info
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Patient Name: $patientName', style: pw.TextStyle(font: fontBold, fontSize: 14)),
                    pw.Text('Email: $patientEmail', style: pw.TextStyle(font: font, fontSize: 12)),
                  ],
                ),
              ),
              pw.SizedBox(height: 15),

              // Condition Details (New Section)
              pw.Container(
                padding: const pw.EdgeInsets.only(left: 10, bottom: 10),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                     pw.Text('Condition Details:', style: pw.TextStyle(font: fontBold, fontSize: 12, decoration: pw.TextDecoration.underline)),
                     pw.SizedBox(height: 5),
                     pw.Row(
                       children: [
                         pw.Text('Concern: ', style: pw.TextStyle(font: fontBold, fontSize: 12)),
                         pw.Text(appointment.concernId, style: pw.TextStyle(font: font, fontSize: 12)),
                         pw.SizedBox(width: 20),
                         pw.Text('Severity: ', style: pw.TextStyle(font: fontBold, fontSize: 12)),
                         pw.Text('${(appointment.severity + 1).toString()}/3.0', style: pw.TextStyle(font: font, fontSize: 12)),
                         pw.SizedBox(width: 20),
                         pw.Text('Duration: ', style: pw.TextStyle(font: fontBold, fontSize: 12)),
                         pw.Text('${appointment.duration} ${appointment.durationType}', style: pw.TextStyle(font: font, fontSize: 12)),
                       ],
                     ),
                  ]
                )
              ),
               pw.SizedBox(height: 20),

              // Prescription Section
              pw.Text(
                'Rx / Prescription',
                style: pw.TextStyle(
                  font: fontBold,
                  fontSize: 20,
                  decoration: pw.TextDecoration.underline,
                ),
              ),
              pw.SizedBox(height: 15),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(15),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  appointment.prescription ?? 'No prescription details provided.',
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 14,
                    lineSpacing: 5,
                  ),
                ),
              ),

              pw.Spacer(),

              // Footer
              pw.Divider(color: PdfColors.grey300),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Generated by OneCall',
                    style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey500),
                  ),
                  pw.Text(
                    'This is a digitally generated prescription.',
                    style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey500),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Prescription_${appointment.date.millisecondsSinceEpoch}.pdf',
    );
  }
}
