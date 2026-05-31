import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/api_service.dart';

enum RecordProviderState { idle, recording, analyzing, success, error }

class RecordProvider extends ChangeNotifier {
  RecordProviderState _state = RecordProviderState.idle;
  int _recordingDurationSeconds = 0;
  Timer? _recordingTimer;
  String? _errorMessage;

  // Mikrofon kaydedici
  final AudioRecorder _audioRecorder = AudioRecorder();
  String? _recordedFilePath;

  // Kayıt Limiti (saniye)
  static const int maxRecordingSeconds = 15;

  // Analysis Progress Checklist State
  int _analysisStepIndex = 0;
  final List<String> _analysisSteps = [
    'Ses alındı',
    'Ses tonu analiz ediliyor',
    'Konuşma metne çevriliyor',
    'Sonuçlar birleştiriliyor',
  ];

  // Active Tab Index
  int _activeTab = 0;

  // Dual-Channel Predictions (4-class distributions)
  Map<String, double> _acousticProbabilities = {};
  Map<String, double> _semanticProbabilities = {};

  // Active Result Data
  String _dominantEmotion = '';
  String _dominantEmotionEmoji = '';
  double _confidence = 0.0;
  String _transcription = '';
  Map<String, double> _emotionProbabilities = {};

  // Kalıcı geçmiş kayıtları listesi
  final List<Map<String, dynamic>> _history = [];

  RecordProvider() {
    _loadHistoryFromStorage();
  }

  // Getters
  RecordProviderState get state => _state;
  int get recordingDurationSeconds => _recordingDurationSeconds;
  int get analysisStepIndex => _analysisStepIndex;
  List<String> get analysisSteps => _analysisSteps;
  int get activeTab => _activeTab;
  String? get errorMessage => _errorMessage;
  
  Map<String, double> get acousticProbabilities => _acousticProbabilities;
  Map<String, double> get semanticProbabilities => _semanticProbabilities;
  
  String get acousticEmotion => _acousticProbabilities.isEmpty 
      ? '' 
      : _acousticProbabilities.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  double get acousticConfidence => _acousticProbabilities.isEmpty 
      ? 0.0 
      : _acousticProbabilities.entries.reduce((a, b) => a.value > b.value ? a : b).value;
  
  String get semanticEmotion => _semanticProbabilities.isEmpty 
      ? '' 
      : _semanticProbabilities.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  double get semanticConfidence => _semanticProbabilities.isEmpty 
      ? 0.0 
      : _semanticProbabilities.entries.reduce((a, b) => a.value > b.value ? a : b).value;

  String get dominantEmotion => _dominantEmotion;
  String get dominantEmotionEmoji => _dominantEmotionEmoji;
  double get confidence => _confidence;
  String get transcription => _transcription;
  Map<String, double> get emotionProbabilities => _emotionProbabilities;
  List<Map<String, dynamic>> get history => _history;

  String get durationString {
    final minutes = (_recordingDurationSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_recordingDurationSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  // Kalan süre (UI'da göstermek için)
  int get remainingSeconds => maxRecordingSeconds - _recordingDurationSeconds;

  String getStepText(int index) {
    if (index == 0) {
      return _analysisStepIndex > 0 ? 'Ses alındı ✓' : 'Ses alınıyor...';
    } else if (index == 1) {
      return _analysisStepIndex > 1 ? 'Ses tonu analiz edildi ✓' : 'Ses tonu analiz ediliyor...';
    } else if (index == 2) {
      return _analysisStepIndex > 2 ? 'Konuşma metne çevrildi ✓' : 'Konuşma metne çevriliyor...';
    } else {
      return _analysisStepIndex > 3 ? 'Sonuçlar hazır ✓' : 'Sonuçlar birleştiriliyor...';
    }
  }

  void setActiveTab(int index) {
    _activeTab = index;
    notifyListeners();
  }

  /// Kalıcı depolamadan geçmişi yükler
  Future<void> _loadHistoryFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('history_records');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = json.decode(jsonStr);
        _history.clear();
        _history.addAll(decoded.map((item) => Map<String, dynamic>.from(item as Map)));
        notifyListeners();
      }
    } catch (e) {
      print("Geçmiş yüklenirken hata oluştu: $e");
    }
  }

  /// Kalıcı depolamaya geçmişi kaydeder
  Future<void> _saveHistoryToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = json.encode(_history);
      await prefs.setString('history_records', jsonStr);
    } catch (e) {
      print("Geçmiş kaydedilirken hata oluştu: $e");
    }
  }

  /// Gerçek mikrofon kaydını başlatır
  Future<void> startRecording() async {
    if (_state == RecordProviderState.recording) return;

    // Mikrofon izni kontrolü
    if (!await _audioRecorder.hasPermission()) {
      _errorMessage = 'Mikrofon izni verilmedi.';
      _state = RecordProviderState.error;
      notifyListeners();
      return;
    }

    // Geçici dosya yolu oluştur
    final tempDir = await getTemporaryDirectory();
    _recordedFilePath = '${tempDir.path}/recorded_audio.wav';

    // WAV formatında kayda başla (16kHz, mono — modellerin beklediği format)
    await _audioRecorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: _recordedFilePath!,
    );

    _state = RecordProviderState.recording;
    _recordingDurationSeconds = 0;
    _errorMessage = null;
    notifyListeners();

    // Sayaç başlat (her saniye artır, 15 sn'de otomatik durdur)
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _recordingDurationSeconds++;
      notifyListeners();

      if (_recordingDurationSeconds >= maxRecordingSeconds) {
        // Süre doldu — otomatik durdur ve analiz başlat
        stopAndAnalyze();
      }
    });
  }

  /// Kaydı durdurur ve API'ye gönderir
  Future<void> stopAndAnalyze() async {
    if (_state != RecordProviderState.recording) return;

    _recordingTimer?.cancel();

    // Mikrofonu durdur
    final path = await _audioRecorder.stop();
    if (path == null || path.isEmpty) {
      _errorMessage = 'Ses kaydı alınamadı.';
      _state = RecordProviderState.error;
      notifyListeners();
      return;
    }
    _recordedFilePath = path;

    _state = RecordProviderState.analyzing;
    _analysisStepIndex = 0;
    notifyListeners();

    try {
      // API'den gelen canlı veri akışını (SSE) dinle
      final stream = ApiService.predictEmotionFromFile(_recordedFilePath!);
      
      await for (final data in stream) {
        if (data.containsKey('error')) {
          _errorMessage = data['error'] as String;
          _state = RecordProviderState.error;
          notifyListeners();
          return;
        }

        if (data.containsKey('step')) {
          final step = data['step'] as int;
          
          if (step >= 1 && step <= 4) {
            _analysisStepIndex = step;
            notifyListeners();
          } else if (step == 5 && data.containsKey('done')) {
            // Final sonuç geldi
            _analysisStepIndex = 5;
            _processApiResult(data);
            _state = RecordProviderState.success;
            notifyListeners();
          }
        }
      }
    } catch (e) {
      _errorMessage = 'Beklenmeyen hata: $e';
      _state = RecordProviderState.error;
      notifyListeners();
    }
  }

  void loadResultFromHistory(Map<String, dynamic> item) {
    _dominantEmotion = item['emotion'] as String;
    _dominantEmotionEmoji = item['emoji'] as String;
    _confidence = item['confidence'] as double;
    _transcription = item['transcription'] as String;
    _emotionProbabilities = Map<String, double>.from(item['probs'] as Map);
    
    _acousticProbabilities = item['acousticProbs'] != null 
        ? Map<String, double>.from(item['acousticProbs'] as Map) 
        : _emotionProbabilities;
    _semanticProbabilities = item['semanticProbs'] != null 
        ? Map<String, double>.from(item['semanticProbs'] as Map) 
        : _emotionProbabilities;
    
    _state = RecordProviderState.success;
    notifyListeners();
  }

  void deleteFromHistory(String id) {
    _history.removeWhere((item) => item['id'] == id);
    _saveHistoryToStorage(); // Kalıcı depolamadan da sil
    notifyListeners();
  }

  void reset() {
    _state = RecordProviderState.idle;
    _recordingDurationSeconds = 0;
    _analysisStepIndex = 0;
    _activeTab = 0;
    _errorMessage = null;
    _recordingTimer?.cancel();
    notifyListeners();
  }

  void _processApiResult(Map<String, dynamic> apiResponse) {
    _transcription = apiResponse['transcription'] as String;
    
    final acoustic = Map<String, dynamic>.from(apiResponse['acousticProbs']);
    final semantic = Map<String, dynamic>.from(apiResponse['semanticProbs']);
    
    _acousticProbabilities = acoustic.map((k, v) => MapEntry(k, (v as num).toDouble()));
    _semanticProbabilities = semantic.map((k, v) => MapEntry(k, (v as num).toDouble()));

    // Hibrit Füzyon (%40 Akustik + %60 Semantik)
    _emotionProbabilities = {};
    for (var emotion in ['Mutlu', 'Nötr', 'Üzgün', 'Öfkeli']) {
      final a = _acousticProbabilities[emotion] ?? 0.0;
      final s = _semanticProbabilities[emotion] ?? 0.0;
      _emotionProbabilities[emotion] = (a * 0.4) + (s * 0.6);
    }

    // En yüksek olanı bul (Dominant)
    final sorted = _emotionProbabilities.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    _dominantEmotion = sorted.first.key;
    _confidence = sorted.first.value;

    // Emoji ataması
    switch (_dominantEmotion) {
      case 'Mutlu': _dominantEmotionEmoji = '😊'; break;
      case 'Üzgün': _dominantEmotionEmoji = '😢'; break;
      case 'Öfkeli': _dominantEmotionEmoji = '😠'; break;
      default: _dominantEmotionEmoji = '😐'; break;
    }

    // Kayıt Geçmişine Ekle
    final now = DateTime.now();
    final dateStr = 'Bugün, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    _history.insert(0, {
      'id': now.millisecondsSinceEpoch.toString(),
      'emotion': _dominantEmotion,
      'emoji': _dominantEmotionEmoji,
      'confidence': _confidence,
      'date': dateStr,
      'transcription': _transcription,
      'probs': _emotionProbabilities,
      'acousticProbs': _acousticProbabilities,
      'semanticProbs': _semanticProbabilities,
    });

    _saveHistoryToStorage(); // Kalıcı depolamaya kaydet
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _audioRecorder.dispose();
    super.dispose();
  }
}
