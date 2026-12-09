import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Diálogo que pregunta al usuario si está bien después de una caída.
///
/// Si no responde en [escalationDelay] (15 s por defecto) muestra un mensaje
/// secundario que refuerza la petición de confirmación.
/// Se cierra con `true` cuando el usuario confirma que está bien.
class FallAlertDialog extends StatefulWidget {
  final Duration escalationDelay;

  const FallAlertDialog({
    super.key,
    this.escalationDelay = const Duration(seconds: 15),
  });

  @override
  State<FallAlertDialog> createState() => _FallAlertDialogState();
}

class _FallAlertDialogState extends State<FallAlertDialog> {
  Timer? _timer;
  bool _escalated = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.escalationDelay, () {
      if (!mounted) return;
      setState(() => _escalated = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // PopScope: el usuario no puede cerrar el diálogo con "atrás";
    // debe confirmar con el botón.
    return PopScope(
      canPop: false,
      child: AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          size: 48,
          color: _escalated ? Colors.red : Colors.orange,
        ),
        title: const Text('¿Estás bien?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Detectamos una posible caída.'),
            if (_escalated) ...[
              const SizedBox(height: 16),
              const Text(
                'No hemos recibido tu respuesta. '
                'Por favor, confirma que te encuentras bien.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Estoy bien'),
          ),
        ],
      ),
    );
  }
}
