import 'dart:convert';
import 'dart:typed_data';

/// Word ya lleno con el texto del compromiso. No hay que copiar los datos.
Uint8List docxDeTexto(String texto) {
  final parrafos = texto.split('\n').map((linea) {
    final limpio = linea
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
    return '<w:p><w:r><w:t xml:space="preserve">$limpio</w:t></w:r></w:p>';
  }).join();
  final documento = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    $parrafos
    <w:sectPr/>
  </w:body>
</w:document>
''';
  return _zip([
    _ArchivoZip(
      '[Content_Types].xml',
      '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
</Types>
''',
    ),
    _ArchivoZip(
      '_rels/.rels',
      '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>
''',
    ),
    _ArchivoZip('word/document.xml', documento),
    _ArchivoZip(
      'word/_rels/document.xml.rels',
      '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"/>
''',
    ),
  ]);
}

class _ArchivoZip {
  _ArchivoZip(this.nombre, this.texto);
  final String nombre;
  final String texto;
}

Uint8List _zip(List<_ArchivoZip> archivos) {
  final locales = BytesBuilder();
  final central = BytesBuilder();
  var offset = 0;
  for (final archivo in archivos) {
    final nombre = utf8.encode(archivo.nombre);
    final datos = utf8.encode(archivo.texto);
    final crc = _crc32(datos);
    final local = BytesBuilder();
    _u32(local, 0x04034b50);
    _u16(local, 20);
    _u16(local, 0);
    _u16(local, 0);
    _u16(local, 0);
    _u16(local, 0);
    _u32(local, crc);
    _u32(local, datos.length);
    _u32(local, datos.length);
    _u16(local, nombre.length);
    _u16(local, 0);
    local.add(nombre);
    local.add(datos);
    final bytesLocal = local.toBytes();
    locales.add(bytesLocal);

    _u32(central, 0x02014b50);
    _u16(central, 20);
    _u16(central, 20);
    _u16(central, 0);
    _u16(central, 0);
    _u16(central, 0);
    _u16(central, 0);
    _u32(central, crc);
    _u32(central, datos.length);
    _u32(central, datos.length);
    _u16(central, nombre.length);
    _u16(central, 0);
    _u16(central, 0);
    _u16(central, 0);
    _u16(central, 0);
    _u32(central, 0);
    _u32(central, offset);
    central.add(nombre);
    offset += bytesLocal.length;
  }
  final centralBytes = central.toBytes();
  final fin = BytesBuilder();
  _u32(fin, 0x06054b50);
  _u16(fin, 0);
  _u16(fin, 0);
  _u16(fin, archivos.length);
  _u16(fin, archivos.length);
  _u32(fin, centralBytes.length);
  _u32(fin, offset);
  _u16(fin, 0);
  final salida = BytesBuilder();
  salida.add(locales.toBytes());
  salida.add(centralBytes);
  salida.add(fin.toBytes());
  return salida.toBytes();
}

void _u16(BytesBuilder b, int v) {
  b.add([v & 0xff, (v >> 8) & 0xff]);
}

void _u32(BytesBuilder b, int v) {
  b.add([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff]);
}

int _crc32(List<int> datos) {
  var crc = 0xffffffff;
  for (final byte in datos) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      if ((crc & 1) == 1) {
        crc = (crc >> 1) ^ 0xedb88320;
      } else {
        crc >>= 1;
      }
    }
  }
  return crc ^ 0xffffffff;
}
