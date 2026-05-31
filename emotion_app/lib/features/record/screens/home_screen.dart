import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/record_provider.dart';
import '../../../core/theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  bool _navigatedToAnalyzing = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    // 15 sn dolduğunda otomatik analiz ekranına geçmek için dinle
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<RecordProvider>(context, listen: false);
      provider.addListener(() {
        if (provider.state == RecordProviderState.analyzing && !_navigatedToAnalyzing && mounted) {
          _navigatedToAnalyzing = true;
          Navigator.pushNamed(context, '/analyzing');
        }
        if (provider.state == RecordProviderState.idle || provider.state == RecordProviderState.recording) {
          _navigatedToAnalyzing = false;
        }
      });
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RecordProvider>(context);
    final isRecording = provider.state == RecordProviderState.recording;

    return Scaffold(
      body: SafeArea(
        child: _buildBody(context, provider),
      ),
      // Hide BottomNavigationBar during recording for maximum focus and safety
      bottomNavigationBar: isRecording
          ? null
          : BottomNavigationBar(
              currentIndex: provider.activeTab,
              onTap: (index) {
                provider.setActiveTab(index);
              },
              backgroundColor: Theme.of(context).colorScheme.surface,
              selectedItemColor: Theme.of(context).colorScheme.primary,
              unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.6),
              showSelectedLabels: true,
              showUnselectedLabels: true,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.mic_rounded),
                  label: 'Analiz',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.history_rounded),
                  label: 'Kayıtlar',
                ),
              ],
            ),
    );
  }

  Widget _buildBody(BuildContext context, RecordProvider provider) {
    switch (provider.activeTab) {
      case 0:
        return _buildAnalizTab(context, provider);
      case 1:
        return _buildHistoryTab(context, provider);
      default:
        return _buildAnalizTab(context, provider);
    }
  }

  // --- TAB 0: ANALİZ (Voice Record Tab) ---
  Widget _buildAnalizTab(BuildContext context, RecordProvider provider) {
    final isRecording = provider.state == RecordProviderState.recording;

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 24),
            // Dynamic Heading
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                isRecording ? 'Dinleniyor...' : 'Ses Duygu Analizi',
                key: ValueKey(isRecording),
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 30,
                    ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            
            // Dynamic Subtitle
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                key: ValueKey(isRecording),
                child: Text(
                  isRecording
                      ? 'Konuşmayı bitirince bırak'
                      : 'Konuşmanı kaydet, model duygu durumunu analiz etsin.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            
            const Spacer(),

            // Animated Waveform when recording
            if (isRecording)
              SizedBox(
                height: 100,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: List.generate(15, (index) {
                        final height = 15 +
                            sin((_pulseController.value * pi * 2) + index * 0.8) * 35 +
                            35;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 6,
                          height: height.clamp(10.0, 80.0),
                          decoration: BoxDecoration(
                            color: index % 2 == 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.primary.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        );
                      }),
                    );
                  },
                ),
              )
            else
              const SizedBox(height: 100),

            const Spacer(),

            // Timer display when recording
            if (isRecording) ...[
              Text(
                provider.durationString,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '${provider.remainingSeconds} sn kaldı',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: provider.remainingSeconds <= 5 ? Colors.redAccent : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 24),
            ],

            // Central Record Button Area
            GestureDetector(
              onLongPressStart: (_) {
                provider.startRecording();
              },
              onLongPressEnd: (_) {
                if (provider.state == RecordProviderState.recording) {
                  provider.stopAndAnalyze();
                }
              },
              child: SizedBox(
                width: 300,
                height: 300,
                child: Stack(
                  alignment: Alignment.center,
                children: [
                  // Pulsing outer glow layers when recording
                  if (isRecording)
                    ...List.generate(2, (index) {
                      return AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          final scale = 1.0 + (_pulseController.value + index * 0.5) % 1.0 * 0.8;
                          final opacity = 0.15 - ((_pulseController.value + index * 0.5) % 1.0) * 0.15;
                          return Container(
                            width: 160 * scale,
                            height: 160 * scale,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(context).colorScheme.primary.withOpacity(opacity.clamp(0.0, 1.0)),
                            ),
                          );
                        },
                      );
                    }),
                  
                  // Tactile Shadow Base Container
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).colorScheme.surface,
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.06),
                          blurRadius: 24,
                          spreadRadius: 2,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Center(
                      // Active core button
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: isRecording ? 80 : 96,
                        height: isRecording ? 80 : 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isRecording 
                              ? Colors.redAccent 
                              : Theme.of(context).colorScheme.primary,
                        ),
                        child: Icon(
                          isRecording ? Icons.square_rounded : Icons.mic_rounded,
                          size: isRecording ? 28 : 36,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ),
            const SizedBox(height: 24),
            
            // Helper action text
            Text(
              isRecording ? 'Kaydetmek için bırakın' : 'Başlamak için basılı tutun',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isRecording 
                        ? Colors.redAccent.withOpacity(0.8) 
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            
            const Spacer(),

            // Bottom Disclaimer
            AnimatedOpacity(
              opacity: isRecording ? 0.0 : 0.6,
              duration: const Duration(milliseconds: 200),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Text(
                  'Ses kaydınız yalnızca analiz için kullanılır.',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontSize: 11,
                      ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // --- TAB 1: KAYITLAR (History Tab) ---
  Widget _buildHistoryTab(BuildContext context, RecordProvider provider) {
    final history = provider.history;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kayıt Geçmişi',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Daha önce gerçekleştirdiğiniz duygu analizleri.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          
          Expanded(
            child: history.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 64,
                          color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Henüz Kayıt Yok',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontSize: 18,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'İlk ses kaydını almak için Analiz sekmesine gidin.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontSize: 14,
                              ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: history.length,
                    itemBuilder: (context, index) {
                      final item = history[index];
                      final emotion = item['emotion'] as String;
                      final emoji = item['emoji'] as String;
                      final confidence = item['confidence'] as double;
                      final date = item['date'] as String;
                      final transcription = item['transcription'] as String;

                      Color emotionColor;
                      switch (emotion) {
                        case 'Mutlu':
                          emotionColor = AppTheme.emotionHappy;
                          break;
                        case 'Nötr':
                          emotionColor = AppTheme.emotionNeutral;
                          break;
                        case 'Üzgün':
                          emotionColor = AppTheme.emotionSad;
                          break;
                        case 'Öfkeli':
                          emotionColor = AppTheme.emotionAngry;
                          break;
                        default:
                          emotionColor = Theme.of(context).colorScheme.primary;
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Container(
                          decoration: AppTheme.cardDecoration,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              onTap: () {
                                provider.loadResultFromHistory(item);
                                Navigator.pushNamed(context, '/result');
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        // Emoji bubble
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: emotionColor.withOpacity(0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            emoji,
                                            style: const TextStyle(fontSize: 20),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        
                                        // Emotion & Confidence
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              emotion,
                                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                    color: emotionColor,
                                                  ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Güven Oranı: %${confidence.toStringAsFixed(0)}',
                                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                                    fontSize: 11,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                        
                                        // Date & Time
                                        Text(
                                          date,
                                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                                fontSize: 12,
                                              ),
                                        ),
                                        const SizedBox(width: 4),
                                        
                                        // Delete Button
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline_rounded, size: 20),
                                          color: Colors.redAccent.withOpacity(0.7),
                                          onPressed: () {
                                            provider.deleteFromHistory(item['id']);
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text('Kayıt geçmişten silindi.'),
                                                duration: Duration(seconds: 1),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    // Transcription snippet
                                    Text(
                                      transcription,
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            fontSize: 14,
                                            height: 1.4,
                                          ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
