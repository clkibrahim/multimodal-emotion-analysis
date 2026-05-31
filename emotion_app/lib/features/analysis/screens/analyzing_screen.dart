import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../record/providers/record_provider.dart';

class AnalyzingScreen extends StatelessWidget {
  const AnalyzingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RecordProvider>(context);
    final activeStep = provider.analysisStepIndex;
    final steps = provider.analysisSteps;

    if (provider.state == RecordProviderState.success) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, '/result');
      });
    } else if (provider.state == RecordProviderState.error) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final msg = provider.errorMessage ?? 'Bilinmeyen hata';
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
        provider.reset();
      });
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              // Header Area
              Text(
                'Analiz ediliyor',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 30,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                'Ses özellikleri çıkarılıyor ve model sonucu hesaplıyor.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      height: 1.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 48),

              // Checklist Steps
              Column(
                children: List.generate(steps.length, (index) {
                  final isCompleted = index < activeStep;
                  final isActive = index == activeStep;
                  
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Row(
                      children: [
                        // Status Indicator
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCompleted
                                ? Theme.of(context).colorScheme.primary
                                : isActive
                                    ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
                                    : Colors.transparent,
                            border: Border.all(
                              color: isCompleted
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: isCompleted
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : isActive
                                    ? SizedBox(
                                        width: 12,
                                        height: 12,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            Theme.of(context).colorScheme.primary,
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(width: 18),
                        
                        // Step Text
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 300),
                          opacity: isActive || isCompleted ? 1.0 : 0.4,
                          child: Text(
                            provider.getStepText(index),
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  fontWeight: isActive || isCompleted
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isCompleted
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context).colorScheme.onSurface,
                                ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
