import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

Future<bool> abrirDocx(List<int> bytes) async {
  final dir = await getTemporaryDirectory();
  final archivo = File('${dir.path}/CrediAPP-compromiso.docx');
  await archivo.writeAsBytes(bytes, flush: true);
  final resultado = await OpenFilex.open(
    archivo.path,
    type:
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  );
  return resultado.type == ResultType.done;
}
