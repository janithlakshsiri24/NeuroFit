import 'package:flutter/material.dart';
import '../../../theme/neurofit_theme.dart';

const Color kAuthAccent = NeuroFitTokens.cyan;

class AuthTextField extends StatelessWidget {
  const AuthTextField(
      {super.key,
      required this.controller,
      required this.label,
      this.prefixIcon,
      this.obscure = false,
      this.keyboardType,
      this.validator,
      this.onToggleObscure});
  final TextEditingController controller;
  final String label;
  final IconData? prefixIcon;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final VoidCallback? onToggleObscure;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        validator: validator,
        style: const TextStyle(color: NeuroFitTokens.textPrimary, fontSize: 15),
        decoration: InputDecoration(
            labelText: label,
            prefixIcon: prefixIcon == null
                ? null
                : Icon(prefixIcon,
                    color: NeuroFitTokens.textSecondary, size: 20),
            suffixIcon: onToggleObscure == null
                ? null
                : IconButton(
                    icon: Icon(
                        obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: NeuroFitTokens.textSecondary),
                    onPressed: onToggleObscure),
            filled: true,
            fillColor: NeuroFitTokens.elevated,
            labelStyle: const TextStyle(color: NeuroFitTokens.textSecondary),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
            border: _border(NeuroFitTokens.borderTop),
            enabledBorder: _border(NeuroFitTokens.borderTop),
            focusedBorder: _border(NeuroFitTokens.cyan, width: 1.5),
            errorBorder: _border(NeuroFitTokens.alert),
            focusedErrorBorder: _border(NeuroFitTokens.alert, width: 1.5)),
      );
  OutlineInputBorder _border(Color color, {double width = 1}) =>
      OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width));
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.loading = false});
  final String label;
  final VoidCallback onPressed;
  final bool loading;
  @override
  Widget build(BuildContext context) => SizedBox(
      height: 54,
      child: FilledButton(
          onPressed: loading ? null : onPressed,
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: NeuroFitTokens.canvas))
              : Text(label,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800))));
}

class AuthFooter extends StatelessWidget {
  const AuthFooter(
      {super.key,
      required this.prompt,
      required this.actionLabel,
      required this.onAction});
  final String prompt, actionLabel;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(
            child: Text(prompt,
                style: const TextStyle(
                    color: NeuroFitTokens.textSecondary, fontSize: 13))),
        TextButton(
            onPressed: onAction,
            child: Text(actionLabel,
                style: const TextStyle(
                    color: NeuroFitTokens.cyan, fontWeight: FontWeight.w700))),
      ]);
}
