import 'package:hive/hive.dart';

part 'downloaded_status.g.dart';

@HiveType(typeId: 0)
class DownloadedStatus extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String filePath;

  @HiveField(2)
  final String fileName;

  @HiveField(3)
  final String type; // 'image' or 'video'

  @HiveField(4)
  final DateTime downloadedAt;

  @HiveField(5)
  final int fileSize;

  @HiveField(6)
  String? thumbnailPath;

  @HiveField(7)
  bool isFavorite;

  DownloadedStatus({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.type,
    required this.downloadedAt,
    required this.fileSize,
    this.thumbnailPath,
    this.isFavorite = false,
  });

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  bool get isImage => type == 'image';
  bool get isVideo => type == 'video';
}

// Manual adapter (since we can't run build_runner)
class DownloadedStatusAdapter extends TypeAdapter<DownloadedStatus> {
  @override
  final int typeId = 0;

  @override
  DownloadedStatus read(BinaryReader reader) {
    return DownloadedStatus(
      id: reader.readString(),
      filePath: reader.readString(),
      fileName: reader.readString(),
      type: reader.readString(),
      downloadedAt: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
      fileSize: reader.readInt(),
      thumbnailPath: reader.read() as String?,
      isFavorite: reader.readBool(),
    );
  }

  @override
  void write(BinaryWriter writer, DownloadedStatus obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.filePath);
    writer.writeString(obj.fileName);
    writer.writeString(obj.type);
    writer.writeInt(obj.downloadedAt.millisecondsSinceEpoch);
    writer.writeInt(obj.fileSize);
    writer.write(obj.thumbnailPath);
    writer.writeBool(obj.isFavorite);
  }
}
