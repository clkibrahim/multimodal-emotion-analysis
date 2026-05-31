import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../record/providers/record_provider.dart';
import '../../../core/theme/app_theme.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  int _currentIndex = 0; // Default active tab "Analiz"

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RecordProvider>(context);

    // Dynamic color selection for dominant emotion
    Color accentColor;
    switch (provider.dominantEmotion) {
      case 'Mutlu':
        accentColor = AppTheme.emotionHappy;
        break;
      case 'Nötr':
        accentColor = AppTheme.emotionNeutral;
        break;
      case 'Üzgün':
        accentColor = AppTheme.emotionSad;
        break;
      case 'Öfkeli':
        accentColor = AppTheme.emotionAngry;
        break;
      default:
        accentColor = Theme.of(context).colorScheme.primary;
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Ses Duygu Analizi',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface),
          onPressed: () {
            provider.reset();
            Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Subtitle
            Text(
              'Analiz Sonucu',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ses kaydınız işlendi ve duygu haritası çıkarıldı.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),

            // Dominant Emotion Card (Tonal Layering)
            Container(
              decoration: AppTheme.cardDecoration,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        provider.dominantEmotionEmoji,
                        style: const TextStyle(fontSize: 32),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Baskın Duygu',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          provider.dominantEmotion,
                          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                                fontSize: 26,
                                color: accentColor,
                              ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      '%${provider.confidence.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontSize: 30,
                            color: accentColor,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Transcript Section
            Text(
              'Transkript',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              decoration: AppTheme.cardDecoration,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(
                  provider.transcription,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.5,
                        fontSize: 16,
                      ),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Çift Kanallı Analiz Detayları Section
            Text(
              'Model Çıktıları (Çift Kanallı)',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              decoration: AppTheme.cardDecoration,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Acoustic model
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.settings_voice_rounded,
                                      size: 16,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Akustik Kanal',
                                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                const SizedBox(height: 4),
                                ...['Mutlu', 'Nötr', 'Üzgün', 'Öfkeli'].map((emotion) {
                                  final p = provider.acousticProbabilities[emotion] ?? 0.0;
                                  final isMax = p == provider.acousticConfidence;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 4.0),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          emotion,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: isMax ? FontWeight.w700 : FontWeight.w500,
                                                color: isMax ? Theme.of(context).colorScheme.onSurface : Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.6),
                                                fontSize: 13,
                                              ),
                                        ),
                                        Text(
                                          '%${p.toStringAsFixed(0)}',
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: isMax ? FontWeight.w800 : FontWeight.w600,
                                                color: isMax ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.6),
                                                fontSize: 13,
                                              ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Semantic model
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 16,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Semantik Kanal',
                                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                const SizedBox(height: 4),
                                ...['Mutlu', 'Nötr', 'Üzgün', 'Öfkeli'].map((emotion) {
                                  final p = provider.semanticProbabilities[emotion] ?? 0.0;
                                  final isMax = p == provider.semanticConfidence;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 4.0),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          emotion,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: isMax ? FontWeight.w700 : FontWeight.w500,
                                                color: isMax ? Theme.of(context).colorScheme.onSurface : Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.6),
                                                fontSize: 13,
                                              ),
                                        ),
                                        Text(
                                          '%${p.toStringAsFixed(0)}',
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: isMax ? FontWeight.w800 : FontWeight.w600,
                                                color: isMax ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.6),
                                                fontSize: 13,
                                              ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Detailed Emotions
            Text(
              'Detaylı Dağılım',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: AppTheme.cardDecoration,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: provider.emotionProbabilities.entries.map((entry) {
                    final emotionName = entry.key;
                    final percentage = entry.value;

                    // Color selection per emotion type
                    Color barColor;
                    switch (emotionName) {
                      case 'Mutlu':
                        barColor = AppTheme.emotionHappy;
                        break;
                      case 'Nötr':
                        barColor = AppTheme.emotionNeutral;
                        break;
                      case 'Üzgün':
                        barColor = AppTheme.emotionSad;
                        break;
                      case 'Öfkeli':
                        barColor = AppTheme.emotionAngry;
                        break;
                      default:
                        barColor = Theme.of(context).colorScheme.primary;
                    }

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                emotionName,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                              ),
                              Text(
                                '%${percentage.toStringAsFixed(1)}',
                                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: percentage / 100,
                              backgroundColor: barColor.withOpacity(0.1),
                              valueColor: AlwaysStoppedAnimation<Color>(barColor),
                              minHeight: 6,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Professional disclaimer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                'Bu sonuç, ses tonundaki özelliklere göre tahmin edilmiştir. Klinik bir tanı amacı taşımaz.',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 12,
                      height: 1.4,
                    ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),

            // Start New Record Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  provider.reset();
                  Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
                },
                child: const Text('Yeni Kayıt Al'),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: provider.activeTab,
        onTap: (index) {
          provider.setActiveTab(index);
          Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
        },
        backgroundColor: Theme.of(context).colorScheme.surface,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.6),
        showSelectedLabels: true,
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.mic),
            label: 'Analiz',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Kayıtlar',
          ),
        ],
      ),
    );
  }
}
