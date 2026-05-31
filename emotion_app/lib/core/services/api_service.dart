import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // AWS Bulut Sunucusu IP Adresi
  static const String baseUrl = 'http://100.52.194.151:8000';

  /// Cihazdan kaydedilen gerçek ses dosyasını API'ye stream olarak gönderir
  static Stream<Map<String, dynamic>> predictEmotionFromFile(String filePath) async* {
    final uri = Uri.parse('$baseUrl/predict');
    final request = http.MultipartRequest('POST', uri);

    request.files.add(
      await http.MultipartFile.fromPath('audio_file', filePath),
    );

    try {
      final response = await request.send();

      if (response.statusCode == 200) {
        final stream = response.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter());

        await for (var line in stream) {
          if (line.trim().isEmpty) continue;
          try {
            final data = json.decode(line);
            yield data;
          } catch (e) {
            print("JSON parse hatası: $line");
          }
        }
      } else {
        final errorBody = await response.stream.bytesToString();
        yield {'error': 'Sunucu Hatası (${response.statusCode}): $errorBody'};
      }
    } catch (e) {
      yield {'error': 'Bağlantı Hatası: $e'};
    }
  }
}
