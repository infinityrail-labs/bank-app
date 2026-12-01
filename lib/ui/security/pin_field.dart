/// The 6-digit MPIN box and the dialog that asks for it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';

Future<String?> askMpin(BuildContext context,
    {String title = 'Enter your MPIN', String? message}) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message != null) ...[
              Text(message, style: context.text.bodyMedium),
              const SizedBox(height: Sp.x3)
            ],
            PinField(
                controller: controller,
                label: 'MPIN',
                fieldKey: const Key('mpin-field'),
                onDone: (v) => Navigator.pop(context, v)),
          ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Confirm')),
      ],
    ),
  );
}

class PinField extends StatelessWidget {
  const PinField(
      {super.key,
      required this.controller,
      required this.label,
      this.fieldKey,
      this.onDone,
      this.autofocus = true});

  final TextEditingController controller;
  final String label;
  final Key? fieldKey;
  final ValueChanged<String>? onDone;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
        key: fieldKey,
        controller: controller,
        autofocus: autofocus,
        obscureText: true,
        keyboardType: TextInputType.number,
        maxLength: 6,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textInputAction: TextInputAction.done,
        onSubmitted: onDone,
        decoration: InputDecoration(
            labelText: label,
            counterText: '',
            prefixIcon: const Icon(Icons.pin_outlined)),
      );
}
