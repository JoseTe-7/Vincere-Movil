import 'package:flutter/material.dart';

/// Slide templates, in carousel order. The keys are the values the native exporters receive.
const clipVisualTemplates = <String, String>{
  'tactical_board': 'Pizarra táctica',
  'minimal_dark': 'Minimalista',
  'sports_card': 'Tarjeta deportiva',
  'scoreboard_tv': 'Marcador TV',
  'custom_image': 'Imagen personalizada',
};

/// One line under each template name in the carousel.
const clipTemplateDescriptions = <String, String>{
  'tactical_board': 'Pista de balonmano sobre fondo oscuro',
  'minimal_dark': 'Solo texto, limpio y sobrio',
  'sports_card': 'Degradado con los colores del club',
  'scoreboard_tv': 'Franja de retransmisión deportiva',
  'custom_image': 'Tu imagen de fondo con el texto encima',
};

/// Built-in HSV picker; avoids adding a dependency and follows the active Material theme.
Future<Color?> showClipColorPickerDialog(
  BuildContext context, {
  required int initialColor,
  required String title,
}) {
  return showDialog<Color>(
    context: context,
    builder: (dialogContext) {
      var hsv = HSVColor.fromColor(Color(initialColor));
      return StatefulBuilder(
        builder: (context, refresh) {
          final color = hsv.toColor();
          final hex = color.toARGB32().toRadixString(16).substring(2).toUpperCase();
          return AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: (MediaQuery.sizeOf(context).width - 80).clamp(220, 360).toDouble(),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '#$hex',
                        style: TextStyle(
                          color: ThemeData.estimateBrightnessForColor(color) == Brightness.dark
                              ? Colors.white
                              : Colors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Tono', style: Theme.of(context).textTheme.labelLarge),
                    Slider(
                      min: 0,
                      max: 360,
                      divisions: 360,
                      value: hsv.hue.clamp(0, 360).toDouble(),
                      onChanged: (value) => refresh(() => hsv = hsv.withHue(value)),
                    ),
                    Text('Saturación', style: Theme.of(context).textTheme.labelLarge),
                    Slider(
                      value: hsv.saturation.clamp(0, 1).toDouble(),
                      onChanged: (value) => refresh(() => hsv = hsv.withSaturation(value)),
                    ),
                    Text('Luminosidad', style: Theme.of(context).textTheme.labelLarge),
                    Slider(
                      value: hsv.value.clamp(0, 1).toDouble(),
                      onChanged: (value) => refresh(() => hsv = hsv.withValue(value)),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final swatch in const [
                          Color(0xFF071426),
                          Color(0xFF25C3E8),
                          Color(0xFFEAF2FA),
                          Color(0xFFE53935),
                          Color(0xFFFFC107),
                          Color(0xFF4CAF50),
                          Color(0xFF3F51B5),
                          Color(0xFF9C27B0),
                          Color(0xFF212121),
                          Color(0xFFFFFFFF),
                        ])
                          InkWell(
                            onTap: () => refresh(() => hsv = HSVColor.fromColor(swatch)),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 27,
                              height: 27,
                              decoration: BoxDecoration(
                                color: swatch,
                                shape: BoxShape.circle,
                                border: Border.all(color: Theme.of(context).colorScheme.outline),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, color), child: const Text('Aplicar')),
            ],
          );
        },
      );
    },
  );
}
