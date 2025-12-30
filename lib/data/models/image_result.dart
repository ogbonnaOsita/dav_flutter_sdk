class ImageResult {
  final String uri;
  final double width;
  final double height;
  final double fileSize;
  final String? fileName;
  final String? type;
  final String? base64;

  ImageResult({
    required this.uri,
    required this.width,
    required this.height,
    required this.fileSize,
    this.fileName,
    this.type,
    this.base64,
  });

  factory ImageResult.fromMap(Map<dynamic, dynamic> m) {
    return ImageResult(
      uri: m['uri'] as String,
      width: (m['width'] as num).toDouble(),
      height: (m['height'] as num).toDouble(),
      fileSize: (m['fileSize'] as num).toDouble(),
      fileName: m['fileName'] as String?,
      type: m['type'] as String?,
      base64: m['base64'] as String?,
    );
  }
}
