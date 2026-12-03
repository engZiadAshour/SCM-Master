import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import '../../features/inspection/data/inspection_model.dart';

class ReportExportService {
  static Future<File> exportInspectionsToCsv(
      List<InspectionModel> inspections) async {
    final rows = <List<dynamic>>[
      [
        'inspection_id',
        'batch_id',
        'product_type',
        'status',
        'predicted_class',
        'confidence',
        'review_status',
        'human_decision',
        'created_at'
      ],
      ...inspections.map((i) => [
            i.id,
            i.batchId ?? '',
            i.productType,
            i.status,
            i.predictedClass ?? '',
            i.confidence ?? '',
            i.reviewStatus,
            i.humanDecision ?? '',
            i.createdAt?.toIso8601String() ?? ''
          ]),
    ];
    final csvText = const ListToCsvConverter(eol: '\r\n').convert(rows);
    final directory = await getApplicationDocumentsDirectory();
    final file = File(
        '${directory.path}${Platform.pathSeparator}freshguard_inspections_${DateTime.now().millisecondsSinceEpoch}.csv');
    // UTF-8 BOM helps spreadsheet software detect Arabic text correctly.
    await file.writeAsBytes([0xEF, 0xBB, 0xBF, ...utf8.encode(csvText)]);
    return file;
  }
}
